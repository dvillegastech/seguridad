//
//  AlertEvent.swift
//  seguridad
//
//  Created by Codex.
//

import Foundation
import SwiftData

@Model
final class AlertEvent {
    var id: UUID
    var typeRaw: String
    var timestamp: Date
    var latitude: Double?
    var longitude: Double?

    var type: AlertType {
        get { AlertType(rawValue: typeRaw) ?? .enter }
        set { typeRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        type: AlertType,
        timestamp: Date = Date(),
        latitude: Double? = nil,
        longitude: Double? = nil
    ) {
        self.id = id
        self.typeRaw = type.rawValue
        self.timestamp = timestamp
        self.latitude = latitude
        self.longitude = longitude
    }
}
