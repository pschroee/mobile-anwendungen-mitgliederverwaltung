//
//  TrainingSession.swift
//  mitgliederverwaltung
//

import Foundation
import FirebaseFirestore

struct TrainingSession: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var scheduleId: String
    var date: Date
    var actualStartTime: Date?
    var actualEndTime: Date?
    var isCancelled: Bool
    var updatedAt: Date

    init(id: String? = nil, scheduleId: String, date: Date, actualStartTime: Date? = nil, actualEndTime: Date? = nil, isCancelled: Bool = false, updatedAt: Date = Date()) {
        self.id = id
        self.scheduleId = scheduleId
        self.date = date
        self.actualStartTime = actualStartTime
        self.actualEndTime = actualEndTime
        self.isCancelled = isCancelled
        self.updatedAt = updatedAt
    }
}
