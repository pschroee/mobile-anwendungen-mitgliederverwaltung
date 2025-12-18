//
//  AppSettings.swift
//  mitgliederverwaltung
//

import SwiftUI

@Observable
final class AppSettings {
    static let shared = AppSettings()

    private var _hasCompletedInitialSetup: Bool = false

    var hasCompletedInitialSetup: Bool {
        get { _hasCompletedInitialSetup }
        set {
            _hasCompletedInitialSetup = newValue
            UserDefaults.standard.set(newValue, forKey: "hasCompletedInitialSetup")
        }
    }

    private init() {
        // Register defaults
        UserDefaults.standard.register(defaults: [
            "hasCompletedInitialSetup": false
        ])

        // Load initial values from UserDefaults
        _hasCompletedInitialSetup = UserDefaults.standard.bool(forKey: "hasCompletedInitialSetup")
    }
}
