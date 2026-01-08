//
//  AttendanceStatus.swift
//  mitgliederverwaltung
//

import Foundation

enum AttendanceStatus: String, Codable, CaseIterable, Identifiable {
    case unknown
    case present
    case absent
    case excused
    case late

    var id: String { rawValue }

    /// Selectable statuses (excludes unknown which is only a default)
    static var selectableStatuses: [AttendanceStatus] {
        [.present, .absent, .excused, .late]
    }

    var localizedName: String {
        switch self {
        case .unknown: return String.localized("attendance.unknown")
        case .present: return String.localized("attendance.present")
        case .absent: return String.localized("attendance.absent")
        case .excused: return String.localized("attendance.excused")
        case .late: return String.localized("attendance.late")
        }
    }

    var iconName: String {
        switch self {
        case .unknown: return "questionmark.circle"
        case .present: return "checkmark.circle.fill"
        case .absent: return "xmark.circle.fill"
        case .excused: return "e.circle.fill"
        case .late: return "clock.fill"
        }
    }
}
