//
//  AppSettings.swift
//  seguridad
//
//  Created by Codex.
//

import Foundation
import SwiftData

@Model
final class AppSettings {
    var id: UUID
    var deviceId: String
    var apnsToken: String?
    var trackingEnabled: Bool
    var apiBaseURL: String
    var watchingDeviceId: String?
    var inviteCode: String?
    var inviteExpiresAt: Date?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        deviceId: String = UUID().uuidString,
        apnsToken: String? = nil,
        trackingEnabled: Bool = false,
        apiBaseURL: String = "http://localhost:8000",
        watchingDeviceId: String? = nil,
        inviteCode: String? = nil,
        inviteExpiresAt: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.deviceId = deviceId
        self.apnsToken = apnsToken
        self.trackingEnabled = trackingEnabled
        self.apiBaseURL = apiBaseURL
        self.watchingDeviceId = watchingDeviceId
        self.inviteCode = inviteCode
        self.inviteExpiresAt = inviteExpiresAt
        self.createdAt = createdAt
    }
}
