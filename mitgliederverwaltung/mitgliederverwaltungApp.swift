//
//  mitgliederverwaltungApp.swift
//  mitgliederverwaltung
//
//  Created by Philipp Schröer on 17.12.25.
//

import SwiftUI
import FirebaseCore

@main
struct mitgliederverwaltungApp: App {
    @State private var localizationManager = LocalizationManager.shared
    @State private var appSettings = AppSettings.shared

    init() {
        FirebaseApp.configure()
        FirebaseService.shared.configure()
        AuthService.shared.setupAuthStateListener()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(localizationManager)
                .environment(appSettings)
                .environment(\.locale, localizationManager.currentLocale)
        }
    }
}
