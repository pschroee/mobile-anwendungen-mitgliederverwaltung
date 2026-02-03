//
//  String+Localization.swift
//  mitgliederverwaltung
//

import Foundation

extension String {
    /// Maps key prefixes to their respective string catalog files
    private static let tableMapping: [String: String] = [
        "auth": "Auth",
        "onboarding": "Auth",
        "member": "Members",
        "members": "Members",
        "gender": "Members",
        "group": "Groups",
        "groups": "Groups",
        "groupChange": "Groups",
        "coach": "Coaches",
        "coaches": "Coaches",
        "coachManagement": "Coaches",
        "attendance": "Attendance",
        "schedule": "Attendance",
        "settings": "Settings",
        "language": "Settings",
        "tab": "Settings",
        "filter": "UI",
        "sort": "UI",
        "search": "UI",
        "badge": "UI",
        "badges": "UI",
        "badgeAward": "UI"
    ]

    /// Returns the table name for a given key
    private static func table(for key: String) -> String {
        let prefix = key.split(separator: ".").first.map(String.init) ?? key
        return tableMapping[prefix] ?? "Common"
    }

    /// Returns a localized string using the current language from LocalizationManager
    static func localized(_ key: String) -> String {
        let tableName = table(for: key)
        return LocalizationManager.shared.currentBundle.localizedString(forKey: key, value: nil, table: tableName)
    }

    /// Returns a localized string with format arguments
    static func localized(_ key: String, _ arguments: CVarArg...) -> String {
        let tableName = table(for: key)
        let format = LocalizationManager.shared.currentBundle.localizedString(forKey: key, value: nil, table: tableName)
        return String(format: format, arguments: arguments)
    }
}
