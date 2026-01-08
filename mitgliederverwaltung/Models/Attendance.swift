//
//  Attendance.swift
//  mitgliederverwaltung
//

import Foundation
import FirebaseFirestore

struct AttendanceHistoryEntry: Codable, Hashable, Identifiable {
    let id: String
    let status: AttendanceStatus
    let coachId: String
    let deviceId: String
    let timestamp: Date

    init(id: String = UUID().uuidString, status: AttendanceStatus, coachId: String, deviceId: String, timestamp: Date = Date()) {
        self.id = id
        self.status = status
        self.coachId = coachId
        self.deviceId = deviceId
        self.timestamp = timestamp
    }
}

struct Attendance: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var memberId: String
    var sessionId: String
    var status: AttendanceStatus
    var notes: String?
    var recordedAt: Date
    var lwwTimestamp: Date
    var lwwCoachId: String
    var lwwDeviceId: String
    var history: [AttendanceHistoryEntry]

    init(id: String? = nil, memberId: String, sessionId: String, status: AttendanceStatus, notes: String? = nil, recordedAt: Date = Date(), lwwTimestamp: Date = Date(), lwwCoachId: String, lwwDeviceId: String, history: [AttendanceHistoryEntry] = []) {
        self.id = id
        self.memberId = memberId
        self.sessionId = sessionId
        self.status = status
        self.notes = notes
        self.recordedAt = recordedAt
        self.lwwTimestamp = lwwTimestamp
        self.lwwCoachId = lwwCoachId
        self.lwwDeviceId = lwwDeviceId
        self.history = history
    }

    mutating func addHistoryEntry(_ entry: AttendanceHistoryEntry) {
        history.append(entry)
    }
}
