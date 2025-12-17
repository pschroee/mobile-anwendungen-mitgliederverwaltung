//
//  AppSettings.swift
//  mitgliederverwaltung
//

import SwiftUI

@Observable
final class AppSettings {
    static let shared = AppSettings()

    private var _selectedCoachId: UUID?
    private var _showOnlyMyGroups: Bool = true
    private var _hasCompletedInitialSetup: Bool = false

    var selectedCoachId: UUID? {
        get { _selectedCoachId }
        set {
            _selectedCoachId = newValue
            UserDefaults.standard.set(newValue?.uuidString, forKey: "selectedCoachId")
        }
    }

    var showOnlyMyGroups: Bool {
        get { _showOnlyMyGroups }
        set {
            _showOnlyMyGroups = newValue
            UserDefaults.standard.set(newValue, forKey: "showOnlyMyGroups")
        }
    }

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
            "showOnlyMyGroups": true,
            "hasCompletedInitialSetup": false
        ])

        // Load initial values from UserDefaults
        if let idString = UserDefaults.standard.string(forKey: "selectedCoachId"),
           let uuid = UUID(uuidString: idString) {
            _selectedCoachId = uuid
        }
        _showOnlyMyGroups = UserDefaults.standard.bool(forKey: "showOnlyMyGroups")
        _hasCompletedInitialSetup = UserDefaults.standard.bool(forKey: "hasCompletedInitialSetup")
    }
}
