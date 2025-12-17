//
//  Gender.swift
//  mitgliederverwaltung
//

import Foundation

enum Gender: String, Codable, CaseIterable, Identifiable {
    case male = "m"
    case female = "w"
    case diverse = "d"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .male: return String(localized: "gender.male")
        case .female: return String(localized: "gender.female")
        case .diverse: return String(localized: "gender.diverse")
        }
    }
}
