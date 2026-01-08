//
//  GroupMembership.swift
//  mitgliederverwaltung
//

import Foundation
import FirebaseFirestore

struct GroupMembership: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var memberId: String
    var groupId: String
    var startDate: Date
    var endDate: Date?
    var notes: String?
    var updatedAt: Date
    var orsetAddId: String
    var orsetRemoved: Bool

    var isActive: Bool { endDate == nil && !orsetRemoved }

    init(id: String? = nil, memberId: String, groupId: String, startDate: Date = Date(), endDate: Date? = nil, notes: String? = nil, updatedAt: Date = Date(), orsetAddId: String = UUID().uuidString, orsetRemoved: Bool = false) {
        self.id = id
        self.memberId = memberId
        self.groupId = groupId
        self.startDate = startDate
        self.endDate = endDate
        self.notes = notes
        self.updatedAt = updatedAt
        self.orsetAddId = orsetAddId
        self.orsetRemoved = orsetRemoved
    }
}
