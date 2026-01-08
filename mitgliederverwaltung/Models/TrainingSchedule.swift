//
//  TrainingSchedule.swift
//  mitgliederverwaltung
//

import Foundation
import FirebaseFirestore

struct TrainingSchedule: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var groupId: String
    var dayOfWeek: Int
    var startTime: Date
    var endTime: Date
    var validFrom: Date
    var validUntil: Date?
    var isActive: Bool
    var updatedAt: Date

    init(id: String? = nil, groupId: String, dayOfWeek: Int, startTime: Date, endTime: Date, validFrom: Date = Date(), validUntil: Date? = nil, isActive: Bool = true, updatedAt: Date = Date()) {
        self.id = id
        self.groupId = groupId
        self.dayOfWeek = dayOfWeek
        self.startTime = startTime
        self.endTime = endTime
        self.validFrom = validFrom
        self.validUntil = validUntil
        self.isActive = isActive
        self.updatedAt = updatedAt
    }
}
