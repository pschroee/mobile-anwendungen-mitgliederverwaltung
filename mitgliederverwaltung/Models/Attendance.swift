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

    var member: Member?
    var session: TrainingSession?

    init(member: Member, session: TrainingSession, status: AttendanceStatus = .present) {
        self.id = UUID()
        self.member = member
        self.session = session
        self.status = status
        self.recordedAt = Date()
    }
}
