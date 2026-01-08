//
//  TrainingSession.swift
//  mitgliederverwaltung
//

import Foundation
import FirebaseFirestore

struct SessionNote: Codable, Hashable, Identifiable {
    let id: String
    let text: String
    let coachId: String
    let timestamp: Date

    init(id: String = UUID().uuidString, text: String, coachId: String, timestamp: Date = Date()) {
        self.id = id
        self.text = text
        self.coachId = coachId
        self.timestamp = timestamp
    }
}

struct TrainingSession: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var scheduleId: String
    var date: Date
    var actualStartTime: Date?
    var actualEndTime: Date?
    var isCancelled: Bool
    var updatedAt: Date
    var notes: [SessionNote]

    init(id: String? = nil, scheduleId: String, date: Date, actualStartTime: Date? = nil, actualEndTime: Date? = nil, isCancelled: Bool = false, updatedAt: Date = Date(), notes: [SessionNote] = []) {
        self.id = id
        self.scheduleId = scheduleId
        self.date = date
        self.actualStartTime = actualStartTime
        self.actualEndTime = actualEndTime
        self.isCancelled = isCancelled
        self.updatedAt = updatedAt
        self.notes = notes
    }

    mutating func addNote(_ note: SessionNote) {
        notes.append(note)
    }
}
