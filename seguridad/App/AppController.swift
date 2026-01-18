//
//  AppController.swift
//  seguridad
//
//  Created by Codex.
//

import Foundation
import SwiftData
import CoreLocation
import Contacts

@MainActor
final class AppController: ObservableObject {
    @Published var authorizationStatus: CLAuthorizationStatus
    @Published var contactStatus: CNAuthorizationStatus
    @Published var trackingEnabled: Bool
    @Published var insideZone: Bool?
    @Published var lastLocation: CLLocation?
    @Published var lastUpdate: Date?
    @Published var lastError: String?
    @Published var pushToken: String?
    @Published var watchingDeviceId: String?
    @Published var inviteCode: String?
    @Published var inviteExpiresAt: Date?

    private let modelContext: ModelContext
    private let locationService: LocationService
    private let notificationService: NotificationService
    private let contactService: ContactService
    private var backendClient: BackendClient?

    private var settings: AppSettings
    private var didRegisterDevice = false
    private var notificationObservers: [NSObjectProtocol] = []

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.locationService = LocationService()
        self.notificationService = NotificationService()
        self.contactService = ContactService()

        let storedSettings = Self.loadOrCreateSettings(context: modelContext)
        self.settings = storedSettings
        self.trackingEnabled = storedSettings.trackingEnabled
        self.authorizationStatus = locationService.authorizationStatus
        self.contactStatus = contactService.authorizationStatus
        self.pushToken = storedSettings.apnsToken
        self.watchingDeviceId = storedSettings.watchingDeviceId
        self.inviteCode = storedSettings.inviteCode
        self.inviteExpiresAt = storedSettings.inviteExpiresAt
        self.backendClient = BackendClient(baseURLString: storedSettings.apiBaseURL)

        bindServices()
        observePushNotifications()
    }

    func onAppear() {
        Task {
            await notificationService.registerForRemoteNotifications()
        }
        if let token = settings.apnsToken, !token.isEmpty {
            handlePushToken(token)
        }
        if trackingEnabled {
            startTrackingIfPossible()
        }
    }

    func registerForPushNotifications() {
        Task {
            await notificationService.registerForRemoteNotifications()
        }
    }

    func requestLocationPermission() {
        locationService.requestAuthorization()
    }

    func requestContactPermission() {
        Task {
            _ = await contactService.requestAccess()
            contactStatus = contactService.authorizationStatus
        }
    }

    func setTrackingEnabled(_ enabled: Bool, safeZone: SafeZone?) {
        trackingEnabled = enabled
        settings.trackingEnabled = enabled
        persistSettings()

        guard enabled else {
            locationService.stopTracking()
            return
        }

        if authorizationStatus == .denied || authorizationStatus == .restricted {
            trackingEnabled = false
            settings.trackingEnabled = false
            persistSettings()
            lastError = "Permite ubicacion en Ajustes para activar el tracking."
            return
        }

        guard let safeZone else {
            trackingEnabled = false
            settings.trackingEnabled = false
            persistSettings()
            lastError = "Define una zona segura primero."
            return
        }

        lastError = nil
        startTrackingIfPossible(with: safeZone)
    }

    func defineSafeZoneFromCurrentLocation() {
        guard let location = lastLocation else {
            lastError = "Aun no hay ubicacion. Espera unos segundos."
            locationService.requestOneLocation()
            return
        }

        if let existing = fetchActiveZone() {
            existing.latitude = location.coordinate.latitude
            existing.longitude = location.coordinate.longitude
            existing.updatedAt = Date()
            persistContext()
            updateSafeZone(existing)
            return
        }

        let zone = SafeZone(
            name: "Zona segura",
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            radiusMeters: 300
        )
        modelContext.insert(zone)
        persistContext()
        updateSafeZone(zone)
    }

    func updateSafeZone(_ zone: SafeZone) {
        zone.updatedAt = Date()
        persistContext()

        if trackingEnabled {
            startTrackingIfPossible(with: zone)
        }
        Task {
            try? await backendClient?.upsertSafeZone(deviceId: settings.deviceId, zone: zone)
        }
    }

    func addContact(name: String, phone: String) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty || !trimmedPhone.isEmpty else { return }

        let contact = Contact(name: trimmedName, phone: trimmedPhone)
        modelContext.insert(contact)
        persistContext()

        Task {
            try? await backendClient?.upsertContact(deviceId: settings.deviceId, contact: contact)
        }
    }

    func deleteContact(_ contact: Contact) {
        modelContext.delete(contact)
        persistContext()
    }

    func linkWithCode(_ code: String) {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        Task {
            do {
                let response = try await backendClient?.confirmSubscription(
                    code: trimmed,
                    subscriberDeviceId: settings.deviceId
                )
                if let ownerDeviceId = response?.ownerDeviceId {
                    settings.watchingDeviceId = ownerDeviceId
                    watchingDeviceId = ownerDeviceId
                    persistSettings()
                }
            } catch {
                lastError = "Codigo invalido o vencido."
            }
        }
    }

    func generateInviteCode() {
        Task {
            do {
                let response = try await backendClient?.requestInvitation(ownerDeviceId: settings.deviceId)
                settings.inviteCode = response?.code
                settings.inviteExpiresAt = response?.expiresAt
                inviteCode = settings.inviteCode
                inviteExpiresAt = settings.inviteExpiresAt
                persistSettings()
            } catch {
                lastError = "No se pudo generar codigo."
            }
        }
    }

    func unlinkDevice() {
        settings.watchingDeviceId = nil
        watchingDeviceId = nil
        persistSettings()
    }

    var deviceId: String {
        settings.deviceId
    }

    var pushStatus: String {
        if let pushToken, !pushToken.isEmpty {
            return "Activo"
        }
        return "Pendiente"
    }

    var insideZoneLabel: String {
        switch insideZone {
        case .some(true):
            return "Dentro"
        case .some(false):
            return "Fuera"
        case .none:
            return "Sin estado"
        }
    }

    private func bindServices() {
        locationService.onAuthorizationChange = { [weak self] status in
            guard let self else { return }
            self.authorizationStatus = status
        }

        locationService.onLocationUpdate = { [weak self] location in
            guard let self else { return }
            self.lastLocation = location
            self.lastUpdate = Date()
            Task {
                try? await self.backendClient?.sendLocation(deviceId: self.settings.deviceId, location: location)
            }
        }

        locationService.onRegionEvent = { [weak self] eventType, location in
            guard let self else { return }
            self.insideZone = eventType == .enter
            let alert = AlertEvent(
                type: eventType,
                timestamp: Date(),
                latitude: location?.coordinate.latitude,
                longitude: location?.coordinate.longitude
            )
            self.modelContext.insert(alert)
            self.persistContext()
            self.notificationService.sendAlert(type: eventType)
            Task {
                try? await self.backendClient?.sendAlert(deviceId: self.settings.deviceId, event: alert)
            }
        }

        locationService.onRegionState = { [weak self] state in
            guard let self else { return }
            switch state {
            case .inside:
                self.insideZone = true
            case .outside:
                self.insideZone = false
            default:
                self.insideZone = nil
            }
        }

        locationService.onError = { [weak self] error in
            self?.lastError = error.localizedDescription
        }
    }

    private func observePushNotifications() {
        let center = NotificationCenter.default
        let tokenObserver = center.addObserver(
            forName: .pushTokenUpdated,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard
                let self,
                let token = notification.userInfo?["token"] as? String,
                !token.isEmpty
            else { return }
            self.handlePushToken(token)
        }
        let errorObserver = center.addObserver(
            forName: .pushTokenFailed,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self else { return }
            if let error = notification.userInfo?["error"] as? String {
                self.lastError = "Push error: \(error)"
            }
        }
        notificationObservers.append(contentsOf: [tokenObserver, errorObserver])
    }

    private func handlePushToken(_ token: String) {
        if settings.apnsToken != token {
            settings.apnsToken = token
            pushToken = token
            persistSettings()
        }
        Task {
            try? await backendClient?.registerDeviceToken(
                deviceId: settings.deviceId,
                token: token,
                environment: Self.apnsEnvironment
            )
        }
    }

    private static var apnsEnvironment: String {
#if DEBUG
        return "sandbox"
#else
        return "production"
#endif
    }

    private func startTrackingIfPossible() {
        guard let zone = fetchActiveZone() else { return }
        startTrackingIfPossible(with: zone)
    }

    private func startTrackingIfPossible(with zone: SafeZone) {
        let config = SafeZoneConfig(
            identifier: zone.id.uuidString,
            latitude: zone.latitude,
            longitude: zone.longitude,
            radiusMeters: zone.radiusMeters
        )
        locationService.startTracking(config: config)

        if !didRegisterDevice {
            Task {
                try? await backendClient?.registerDevice(deviceId: settings.deviceId)
                didRegisterDevice = true
            }
        }
    }

    private func fetchActiveZone() -> SafeZone? {
        let descriptor = FetchDescriptor<SafeZone>()
        let zones = (try? modelContext.fetch(descriptor)) ?? []
        return zones.first(where: { $0.isActive }) ?? zones.first
    }

    private static func loadOrCreateSettings(context: ModelContext) -> AppSettings {
        let descriptor = FetchDescriptor<AppSettings>()
        if let settings = try? context.fetch(descriptor).first {
            return settings
        }

        let settings = AppSettings()
        context.insert(settings)
        try? context.save()
        return settings
    }

    private func persistSettings() {
        persistContext()
        backendClient = BackendClient(baseURLString: settings.apiBaseURL)
    }

    private func persistContext() {
        do {
            try modelContext.save()
        } catch {
            lastError = "No se pudo guardar: \(error.localizedDescription)"
        }
    }
}

extension AppController {
    static var preview: AppController {
        let schema = Schema([AppSettings.self, SafeZone.self, Contact.self, AlertEvent.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: [configuration])
        let controller = AppController(modelContext: container.mainContext)
        return controller
    }
}
