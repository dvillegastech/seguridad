//
//  seguridadApp.swift
//  seguridad
//
//  Created by david on 18/01/2026.
//

import SwiftUI
import SwiftData

@main
struct seguridadApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    private let modelContainer: ModelContainer
    @StateObject private var appController: AppController

    init() {
        let schema = Schema([
            AppSettings.self,
            SafeZone.self,
            Contact.self,
            AlertEvent.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            self.modelContainer = container
            _appController = StateObject(wrappedValue: AppController(modelContext: container.mainContext))
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appController)
        }
        .modelContainer(modelContainer)
    }
}
