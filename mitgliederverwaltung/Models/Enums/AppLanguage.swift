//
//  AppLanguage.swift
//  mitgliederverwaltung
//

import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case system = ""
    case english = "en"
    case german = "de"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return String(localized: "language.system")
        case .english: return "English"
        case .german: return "Deutsch"
        }
    }

    var locale: Locale {
        switch self {
        case .system: return Locale.current
        case .english: return Locale(identifier: "en")
        case .german: return Locale(identifier: "de")
        }
    }
}
