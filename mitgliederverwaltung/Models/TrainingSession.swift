//
//  TrainingSession.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class TrainingSession {
    var id: UUID
    var date: Date
    var actualStartTime: Date?
    var actualEndTime: Date?
    var notes: String?
    var isCancelled: Bool

    var schedule: TrainingSchedule?

    @Relationship(deleteRule: .cascade, inverse: \Attendance.session)
    var attendanceRecords: [Attendance] = []

    var group: Group? {
        schedule?.group
    }

    init(schedule: TrainingSchedule, date: Date) {
        self.id = UUID()
        self.schedule = schedule
        self.date = date
        self.isCancelled = false
    }
}
