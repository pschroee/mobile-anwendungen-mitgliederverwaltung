//
//  LocalizationManager.swift
//  mitgliederverwaltung
//

import SwiftUI

@Observable
final class LocalizationManager {
    static let shared = LocalizationManager()

    // English only - use Bundle.main directly
    let currentBundle: Bundle = .main
    let currentLocale: Locale = Locale(identifier: "en")
    private(set) var refreshTrigger: UUID = UUID()

    private init() {}

    var currentLanguage: AppLanguage {
        .english
    }

    func setLanguage(_ language: AppLanguage) {
        // English only - no language switching needed
        refreshTrigger = UUID()
    }

    /// Localized string using main bundle
    func localized(_ key: String) -> String {
        currentBundle.localizedString(forKey: key, value: nil, table: nil)
    }

    /// Localized string with format arguments
    func localized(_ key: String, _ arguments: CVarArg...) -> String {
        let format = currentBundle.localizedString(forKey: key, value: nil, table: nil)
        return String(format: format, arguments: arguments)
    }
}
