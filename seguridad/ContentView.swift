//
//  ContentView.swift
//  seguridad
//
//  Created by david on 18/01/2026.
//

import SwiftUI
import SwiftData
import CoreLocation
import Contacts

struct ContentView: View {
    @EnvironmentObject private var controller: AppController
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \SafeZone.updatedAt, order: .reverse) private var safeZones: [SafeZone]
    @Query(sort: \Contact.name) private var contacts: [Contact]
    @Query(sort: \AlertEvent.timestamp, order: .reverse) private var events: [AlertEvent]

    @State private var isAddContactPresented = false
    @State private var isContactPickerPresented = false
    @State private var followCode = ""

    private let pageBackground = Color(red: 0.96, green: 0.95, blue: 0.92)
    private let cardBackground = Color.white
    private let accent = Color(red: 0.15, green: 0.47, blue: 0.45)

    private var activeZone: SafeZone? {
        safeZones.first(where: { $0.isActive }) ?? safeZones.first
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                statusCard
                zoneCard
                linkCard
                contactsCard
                historyCard
            }
            .padding(20)
        }
        .background(pageBackground)
        .onAppear {
            controller.onAppear()
        }
        .sheet(isPresented: $isAddContactPresented) {
            AddContactView { name, phone in
                controller.addContact(name: name, phone: phone)
            }
        }
        .sheet(isPresented: $isContactPickerPresented) {
            ContactPicker { contact in
                let name = [contact.givenName, contact.familyName].joined(separator: " ").trimmingCharacters(in: .whitespaces)
                let phone = contact.phoneNumbers.first?.value.stringValue ?? ""
                if !name.isEmpty || !phone.isEmpty {
                    controller.addContact(name: name, phone: phone)
                }
                isContactPickerPresented = false
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Seguridad")
                .font(.system(size: 34, weight: .semibold, design: .rounded))
            Text("Alertas de entrada y salida, en tiempo real.")
                .font(.system(size: 16, weight: .regular, design: .rounded))
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, 6)
    }

    private var statusCard: some View {
        SectionCard(title: "Estado", background: cardBackground) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Tracking")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                        Text(controller.authorizationStatus.description)
                            .font(.system(size: 13, weight: .regular, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { controller.trackingEnabled },
                        set: { controller.setTrackingEnabled($0, safeZone: activeZone) }
                    ))
                    .labelsHidden()
                }

                HStack(spacing: 12) {
                    StatusPill(
                        text: controller.insideZoneLabel,
                        color: insideZoneColor(accent: accent)
                    )
                    StatusPill(
                        text: "Push \(controller.pushStatus)",
                        color: controller.pushStatus == "Activo" ? accent : .gray
                    )
                    if let lastUpdate = controller.lastUpdate {
                        Text("Ultima actualizacion: \(lastUpdate.formatted(date: .abbreviated, time: .shortened))")
                            .font(.system(size: 12, weight: .regular, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                }

                if let error = controller.lastError {
                    Text(error)
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundStyle(.red)
                }

                HStack(spacing: 12) {
                    Button("Permitir ubicacion") {
                        controller.requestLocationPermission()
                    }
                    .buttonStyle(.bordered)

                    Button("Activar push") {
                        controller.registerForPushNotifications()
                    }
                    .buttonStyle(.bordered)

                    Button("Permitir contactos") {
                        controller.requestContactPermission()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    private var zoneCard: some View {
        SectionCard(title: "Zona segura", background: cardBackground) {
            VStack(alignment: .leading, spacing: 12) {
                if let zone = activeZone {
                    Text(zone.name)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                    Text("Centro: \(zone.latitude, format: .number.precision(.fractionLength(4))) , \(zone.longitude, format: .number.precision(.fractionLength(4)))")
                        .font(.system(size: 12, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)

                    Slider(
                        value: Binding(
                            get: { zone.radiusMeters },
                            set: { newValue in
                                zone.radiusMeters = newValue
                                controller.updateSafeZone(zone)
                            }
                        ),
                        in: 100...3000,
                        step: 50
                    )

                    Text("Radio: \(Int(zone.radiusMeters)) m")
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                } else {
                    Text("No hay zona definida.")
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                Button("Definir zona con ubicacion actual") {
                    controller.defineSafeZoneFromCurrentLocation()
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)
            }
        }
    }

    private var contactsCard: some View {
        SectionCard(title: "Contactos", background: cardBackground) {
            VStack(alignment: .leading, spacing: 12) {
                if contacts.isEmpty {
                    Text("Agrega contactos autorizados para alertas.")
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(contacts) { contact in
                        ContactRow(contact: contact) {
                            controller.deleteContact(contact)
                        }
                    }
                }

                HStack(spacing: 12) {
                    Button("Agregar manual") {
                        isAddContactPresented = true
                    }
                    .buttonStyle(.bordered)

                    Button("Importar contacto") {
                        isContactPickerPresented = true
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    private var linkCard: some View {
        SectionCard(title: "Vinculo", background: cardBackground) {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Tu codigo de invitacion")
                        .font(.system(size: 12, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                    if let code = controller.inviteCode {
                        Text(code)
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .textSelection(.enabled)
                    } else {
                        Text("Genera un codigo para compartir.")
                            .font(.system(size: 13, weight: .regular, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    if let expires = controller.inviteExpiresAt {
                        Text("Expira: \(expires.formatted(date: .abbreviated, time: .shortened))")
                            .font(.system(size: 12, weight: .regular, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                }

                TextField("Codigo de tu familiar", text: $followCode)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.never)

                HStack(spacing: 12) {
                    Button("Generar codigo") {
                        controller.generateInviteCode()
                    }
                    .buttonStyle(.bordered)

                    Button("Vincular") {
                        controller.linkWithCode(followCode)
                        followCode = ""
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)

                    if controller.watchingDeviceId != nil {
                        Button("Desvincular") {
                            controller.unlinkDevice()
                        }
                        .buttonStyle(.bordered)
                    }
                }

                if let linked = controller.watchingDeviceId {
                    Text("Siguiendo: \(linked)")
                        .font(.system(size: 12, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var historyCard: some View {
        SectionCard(title: "Historial", background: cardBackground) {
            VStack(alignment: .leading, spacing: 10) {
                if events.isEmpty {
                    Text("Aun no hay alertas.")
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(events.prefix(8)) { event in
                        HStack {
                            Text(event.type.label)
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                            Spacer()
                            Text(event.timestamp.formatted(date: .abbreviated, time: .shortened))
                                .font(.system(size: 12, weight: .regular, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    private func insideZoneColor(accent: Color) -> Color {
        switch controller.insideZone {
        case .some(true):
            return accent
        case .some(false):
            return .orange
        case .none:
            return .gray
        }
    }
}

private struct SectionCard<Content: View>: View {
    let title: String
    let background: Color
    let content: Content

    init(title: String, background: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.background = background
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
            content
        }
        .padding(16)
        .background(background)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 6)
    }
}

private struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

private struct ContactRow: View {
    let contact: Contact
    let onDelete: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(contact.name.isEmpty ? "Sin nombre" : contact.name)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                Text(contact.phone)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
            }
        }
    }
}

private struct AddContactView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var phone = ""

    let onSave: (String, String) -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Nuevo contacto")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))

                TextField("Nombre", text: $name)
                    .textFieldStyle(.roundedBorder)

                TextField("Telefono", text: $phone)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.phonePad)

                Button("Guardar") {
                    onSave(name.trimmingCharacters(in: .whitespaces), phone.trimmingCharacters(in: .whitespaces))
                    dismiss()
                }
                .buttonStyle(.borderedProminent)

                Spacer()
            }
            .padding(20)
            .navigationTitle("Agregar")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
            }
        }
    }
}

private extension CLAuthorizationStatus {
    var description: String {
        switch self {
        case .authorizedAlways:
            return "Siempre autorizado"
        case .authorizedWhenInUse:
            return "Solo en uso"
        case .denied:
            return "Denegado"
        case .restricted:
            return "Restringido"
        case .notDetermined:
            return "Sin permiso"
        @unknown default:
            return "Desconocido"
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppController.preview)
        .modelContainer(for: [AppSettings.self, SafeZone.self, Contact.self, AlertEvent.self], inMemory: true)
}
