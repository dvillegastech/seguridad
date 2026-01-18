//
//  Contact.swift
//  seguridad
//
//  Created by Codex.
//

import Foundation
import SwiftData

@Model
final class Contact {
    var id: UUID
    var name: String
    var phone: String
    var createdAt: Date

    init(id: UUID = UUID(), name: String, phone: String, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.phone = phone
        self.createdAt = createdAt
    }
}
