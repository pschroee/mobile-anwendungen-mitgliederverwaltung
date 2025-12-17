//
//  String+Localization.swift
//  mitgliederverwaltung
//

import Foundation

extension String {
    /// Returns a localized string using the current language from LocalizationManager
    static func localized(_ key: String) -> String {
        LocalizationManager.shared.currentBundle.localizedString(forKey: key, value: nil, table: nil)
    }

    /// Returns a localized string with format arguments
    static func localized(_ key: String, _ arguments: CVarArg...) -> String {
        let format = LocalizationManager.shared.currentBundle.localizedString(forKey: key, value: nil, table: nil)
        return String(format: format, arguments: arguments)
    }
}
