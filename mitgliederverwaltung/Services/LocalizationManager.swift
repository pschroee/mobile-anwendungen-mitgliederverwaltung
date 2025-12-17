//
//  LocalizationManager.swift
//  mitgliederverwaltung
//

import SwiftUI

@Observable
final class LocalizationManager {
    static let shared = LocalizationManager()

    private(set) var currentLocale: Locale
    private(set) var refreshTrigger: UUID = UUID()

    private init() {
        let savedLanguage = UserDefaults.standard.string(forKey: "selectedLanguage") ?? ""
        let language = AppLanguage(rawValue: savedLanguage) ?? .system

        if language == .system {
            // Check if system language is supported, otherwise use English
            let systemLanguage = Locale.current.language.languageCode?.identifier ?? "en"
            if systemLanguage == "de" {
                self.currentLocale = Locale(identifier: "de")
            } else {
                self.currentLocale = Locale(identifier: "en")
            }
        } else {
            self.currentLocale = Locale(identifier: language.rawValue)
        }
    }

    var currentLanguage: AppLanguage {
        let savedLanguage = UserDefaults.standard.string(forKey: "selectedLanguage") ?? ""
        return AppLanguage(rawValue: savedLanguage) ?? .system
    }

    func setLanguage(_ language: AppLanguage) {
        UserDefaults.standard.set(language.rawValue, forKey: "selectedLanguage")

        if language == .system {
            let systemLanguage = Locale.current.language.languageCode?.identifier ?? "en"
            if systemLanguage == "de" {
                currentLocale = Locale(identifier: "de")
            } else {
                currentLocale = Locale(identifier: "en")
            }
        } else {
            currentLocale = Locale(identifier: language.rawValue)
        }

        // Update UserDefaults for Bundle override
        UserDefaults.standard.set(
            language == .system ? nil : [language.rawValue],
            forKey: "AppleLanguages"
        )

        // Trigger view refresh
        refreshTrigger = UUID()
    }
}
