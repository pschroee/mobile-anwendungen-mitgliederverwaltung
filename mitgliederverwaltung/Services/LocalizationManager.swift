//
//  LocalizationManager.swift
//  mitgliederverwaltung
//

import SwiftUI

@Observable
final class LocalizationManager {
    static let shared = LocalizationManager()

    private(set) var currentLocale: Locale
    private(set) var currentBundle: Bundle
    private(set) var refreshTrigger: UUID = UUID()

    private init() {
        let savedLanguage = UserDefaults.standard.string(forKey: "selectedLanguage") ?? ""
        let language = AppLanguage(rawValue: savedLanguage) ?? .system

        let languageCode: String
        if language == .system {
            // Check if system language is supported, otherwise use English
            let systemLanguage = Locale.current.language.languageCode?.identifier ?? "en"
            languageCode = systemLanguage == "de" ? "de" : "en"
        } else {
            languageCode = language.rawValue
        }

        self.currentLocale = Locale(identifier: languageCode)
        self.currentBundle = Self.bundle(for: languageCode)
    }

    var currentLanguage: AppLanguage {
        let savedLanguage = UserDefaults.standard.string(forKey: "selectedLanguage") ?? ""
        return AppLanguage(rawValue: savedLanguage) ?? .system
    }

    func setLanguage(_ language: AppLanguage) {
        UserDefaults.standard.set(language.rawValue, forKey: "selectedLanguage")

        let languageCode: String
        if language == .system {
            let systemLanguage = Locale.current.language.languageCode?.identifier ?? "en"
            languageCode = systemLanguage == "de" ? "de" : "en"
        } else {
            languageCode = language.rawValue
        }

        currentLocale = Locale(identifier: languageCode)
        currentBundle = Self.bundle(for: languageCode)

        // Trigger view refresh
        refreshTrigger = UUID()
    }

    private static func bundle(for languageCode: String) -> Bundle {
        guard let path = Bundle.main.path(forResource: languageCode, ofType: "lproj"),
              let bundle = Bundle(path: path) else {
            return Bundle.main
        }
        return bundle
    }

    /// Localized string using the current language bundle
    func localized(_ key: String) -> String {
        currentBundle.localizedString(forKey: key, value: nil, table: nil)
    }

    /// Localized string with format arguments
    func localized(_ key: String, _ arguments: CVarArg...) -> String {
        let format = currentBundle.localizedString(forKey: key, value: nil, table: nil)
        return String(format: format, arguments: arguments)
    }
}
