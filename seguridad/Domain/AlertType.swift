//
//  AlertType.swift
//  seguridad
//
//  Created by Codex.
//

import Foundation

enum AlertType: String, Codable {
    case enter
    case exit

    var label: String {
        switch self {
        case .enter:
            return "Ingreso"
        case .exit:
            return "Salida"
        }
    }
}
