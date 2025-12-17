//
//  TrainingSchedule.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class TrainingSchedule {
    var id: UUID
    var dayOfWeek: Int // 1 = Sunday, 2 = Monday, etc. (Calendar standard)
    var startTime: Date // Time component only
    var endTime: Date // Time component only
    var validFrom: Date
    var validUntil: Date?
    var isActive: Bool

    var group: Group?

    @Relationship(deleteRule: .cascade, inverse: \TrainingSession.schedule)
    var sessions: [TrainingSession] = []

    var dayOfWeekName: String {
        let formatter = DateFormatter()
        formatter.locale = LocalizationManager.shared.currentLocale
        let weekdaySymbols = formatter.weekdaySymbols ?? []
        guard dayOfWeek >= 1 && dayOfWeek <= 7 else { return "" }
        return weekdaySymbols[dayOfWeek - 1]
    }

    var timeRangeFormatted: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return "\(formatter.string(from: startTime)) - \(formatter.string(from: endTime))"
    }

    init(group: Group, dayOfWeek: Int, startTime: Date, endTime: Date, validFrom: Date = Date(), validUntil: Date? = nil) {
        self.id = UUID()
        self.group = group
        self.dayOfWeek = dayOfWeek
        self.startTime = startTime
        self.endTime = endTime
        self.validFrom = validFrom
        self.validUntil = validUntil
        self.isActive = true
    }
}
