//
//  AppSettings.swift
//  mitgliederverwaltung
//

import SwiftUI

@Observable
final class AppSettings {
    static let shared = AppSettings()

    var selectedCoachId: UUID? {
        get {
            guard let idString = UserDefaults.standard.string(forKey: "selectedCoachId"),
                  let uuid = UUID(uuidString: idString) else {
                return nil
            }
            return uuid
        }
        set {
            UserDefaults.standard.set(newValue?.uuidString, forKey: "selectedCoachId")
        }
    }

    var showOnlyMyGroups: Bool {
        get {
            UserDefaults.standard.bool(forKey: "showOnlyMyGroups")
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "showOnlyMyGroups")
        }
    }

    var hasCompletedInitialSetup: Bool {
        get {
            UserDefaults.standard.bool(forKey: "hasCompletedInitialSetup")
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "hasCompletedInitialSetup")
        }
    }

    private init() {
        // Register defaults
        UserDefaults.standard.register(defaults: [
            "showOnlyMyGroups": true,
            "hasCompletedInitialSetup": false
        ])
    }
}
