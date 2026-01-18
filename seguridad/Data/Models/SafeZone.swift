//
//  SafeZone.swift
//  seguridad
//
//  Created by Codex.
//

import Foundation
import SwiftData

@Model
final class SafeZone {
    var id: UUID
    var name: String
    var latitude: Double
    var longitude: Double
    var radiusMeters: Double
    var isActive: Bool
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        latitude: Double,
        longitude: Double,
        radiusMeters: Double,
        isActive: Bool = true,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.radiusMeters = radiusMeters
        self.isActive = isActive
        self.updatedAt = updatedAt
    }
}
