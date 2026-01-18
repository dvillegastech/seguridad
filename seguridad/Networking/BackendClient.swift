//
//  BackendClient.swift
//  seguridad
//
//  Created by Codex.
//

import Foundation
import CoreLocation

struct BackendClient {
    private let baseURL: URL?
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(baseURLString: String) {
        self.baseURL = URL(string: baseURLString)
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func registerDevice(deviceId: String) async throws {
        try await post("devices/register", body: DeviceRegisterRequest(deviceId: deviceId, platform: "ios"))
    }

    func registerDeviceToken(deviceId: String, token: String, environment: String) async throws {
        let payload = DeviceTokenRequest(deviceId: deviceId, token: token, environment: environment)
        try await post("device-tokens", body: payload)
    }

    func sendLocation(deviceId: String, location: CLLocation) async throws {
        let payload = LocationUpdateRequest(
            deviceId: deviceId,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            accuracy: location.horizontalAccuracy,
            timestamp: Date()
        )
        try await post("locations", body: payload)
    }

    func sendAlert(deviceId: String, event: AlertEvent) async throws {
        let payload = AlertEventRequest(
            deviceId: deviceId,
            type: event.type.rawValue,
            timestamp: event.timestamp,
            latitude: event.latitude,
            longitude: event.longitude
        )
        try await post("alerts", body: payload)
    }

    func upsertSafeZone(deviceId: String, zone: SafeZone) async throws {
        let payload = SafeZoneRequest(
            deviceId: deviceId,
            name: zone.name,
            latitude: zone.latitude,
            longitude: zone.longitude,
            radiusMeters: zone.radiusMeters,
            isActive: zone.isActive
        )
        try await post("safezones", body: payload)
    }

    func upsertContact(deviceId: String, contact: Contact) async throws {
        let payload = ContactRequest(
            deviceId: deviceId,
            name: contact.name,
            phone: contact.phone
        )
        try await post("contacts", body: payload)
    }

    func subscribe(ownerDeviceId: String, subscriberDeviceId: String) async throws {
        let payload = SubscriptionRequest(
            ownerDeviceId: ownerDeviceId,
            subscriberDeviceId: subscriberDeviceId
        )
        try await post("subscriptions", body: payload)
    }

    func requestInvitation(ownerDeviceId: String) async throws -> InvitationResponse {
        let payload = InvitationRequest(ownerDeviceId: ownerDeviceId)
        return try await postWithResponse("invites", body: payload)
    }

    func confirmSubscription(code: String, subscriberDeviceId: String) async throws -> SubscriptionConfirmResponse {
        let payload = SubscriptionConfirmRequest(code: code, subscriberDeviceId: subscriberDeviceId)
        return try await postWithResponse("subscriptions/confirm", body: payload)
    }

    private func post<T: Encodable>(_ path: String, body: T) async throws {
        guard let baseURL else { return }
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)

        let (_, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendClientError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw BackendClientError.httpError(httpResponse.statusCode)
        }
    }

    private func postWithResponse<T: Encodable, R: Decodable>(_ path: String, body: T) async throws -> R {
        guard let baseURL else { throw BackendClientError.invalidResponse }
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendClientError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw BackendClientError.httpError(httpResponse.statusCode)
        }
        return try decoder.decode(R.self, from: data)
    }
}

enum BackendClientError: Error {
    case invalidResponse
    case httpError(Int)
}
