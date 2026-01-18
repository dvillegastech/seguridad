//
//  APIModels.swift
//  seguridad
//
//  Created by Codex.
//

import Foundation

struct DeviceRegisterRequest: Codable {
    let deviceId: String
    let platform: String
}

struct DeviceTokenRequest: Codable {
    let deviceId: String
    let token: String
    let environment: String
}

struct LocationUpdateRequest: Codable {
    let deviceId: String
    let latitude: Double
    let longitude: Double
    let accuracy: Double
    let timestamp: Date
}

struct AlertEventRequest: Codable {
    let deviceId: String
    let type: String
    let timestamp: Date
    let latitude: Double?
    let longitude: Double?
}

struct SafeZoneRequest: Codable {
    let deviceId: String
    let name: String
    let latitude: Double
    let longitude: Double
    let radiusMeters: Double
    let isActive: Bool
}

struct ContactRequest: Codable {
    let deviceId: String
    let name: String
    let phone: String
}

struct SubscriptionRequest: Codable {
    let ownerDeviceId: String
    let subscriberDeviceId: String
}

struct InvitationRequest: Codable {
    let ownerDeviceId: String
}

struct InvitationResponse: Codable {
    let code: String
    let expiresAt: Date
}

struct SubscriptionConfirmRequest: Codable {
    let code: String
    let subscriberDeviceId: String
}

struct SubscriptionConfirmResponse: Codable {
    let ownerDeviceId: String
}
