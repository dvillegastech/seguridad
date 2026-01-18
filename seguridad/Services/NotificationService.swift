//
//  NotificationService.swift
//  seguridad
//
//  Created by Codex.
//

import Foundation
import UserNotifications
import UIKit

final class NotificationService {
    private let center = UNUserNotificationCenter.current()

    func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                continuation.resume(returning: granted)
            }
        }
    }

    @MainActor
    func registerForRemoteNotifications() async {
        let granted = await requestAuthorization()
        guard granted else { return }
        UIApplication.shared.registerForRemoteNotifications()
    }

    func sendAlert(type: AlertType) {
        let content = UNMutableNotificationContent()
        content.title = "Seguridad"
        content.body = type == .enter ? "Ingreso a la zona segura." : "Salida de la zona segura."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        center.add(request)
    }
}
