//
//  Attendance.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class Attendance {
    var id: UUID
    var status: AttendanceStatus
    var notes: String?
    var recordedAt: Date

    var swimmer: Swimmer?
    var session: TrainingSession?

    init(swimmer: Swimmer, session: TrainingSession, status: AttendanceStatus = .present) {
        self.id = UUID()
        self.swimmer = swimmer
        self.session = session
        self.status = status
        self.recordedAt = Date()
    }
}
