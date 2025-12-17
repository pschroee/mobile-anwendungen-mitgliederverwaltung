//
//  AttendanceStatus.swift
//  mitgliederverwaltung
//

import Foundation

enum AttendanceStatus: String, Codable, CaseIterable, Identifiable {
    case present
    case absent
    case excused
    case late

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .present: return String(localized: "attendance.present")
        case .absent: return String(localized: "attendance.absent")
        case .excused: return String(localized: "attendance.excused")
        case .late: return String(localized: "attendance.late")
        }
    }

    var iconName: String {
        switch self {
        case .present: return "checkmark.circle.fill"
        case .absent: return "xmark.circle.fill"
        case .excused: return "e.circle.fill"
        case .late: return "clock.fill"
        }
    }
}
