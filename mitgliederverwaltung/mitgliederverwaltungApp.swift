//
//  mitgliederverwaltungApp.swift
//  mitgliederverwaltung
//
//  Created by Philipp Schröer on 17.12.25.
//

import SwiftUI
import SwiftData

@main
struct mitgliederverwaltungApp: App {
    @State private var localizationManager = LocalizationManager.shared
    @State private var appSettings = AppSettings.shared
    @State private var authService = AuthenticationService.shared

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Swimmer.self,
            Group.self,
            GroupMembership.self,
            Badge.self,
            BadgeAward.self,
            Coach.self,
            TrainingSchedule.self,
            TrainingSession.self,
            Attendance.self
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(localizationManager)
                .environment(appSettings)
                .environment(authService)
                .environment(\.locale, localizationManager.currentLocale)
                .onAppear {
                    let seedService = SeedDataService(modelContext: sharedModelContainer.mainContext)
                    seedService.seedInitialDataIfNeeded()
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
