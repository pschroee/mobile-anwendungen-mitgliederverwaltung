//
//  Group.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class Group {
    var id: UUID
    var name: String
    var displayOrder: Int
    var colorHex: String?
    var isActive: Bool
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \GroupMembership.group)
    var memberships: [GroupMembership] = []

    @Relationship(inverse: \Coach.assignedGroups)
    var coaches: [Coach] = []

    @Relationship(deleteRule: .cascade, inverse: \TrainingSchedule.group)
    var trainingSchedules: [TrainingSchedule] = []

    var currentMembers: [Swimmer] {
        memberships
            .filter { $0.endDate == nil }
            .compactMap { $0.swimmer }
    }

    var memberCount: Int {
        currentMembers.count
    }

    init(name: String, displayOrder: Int = 0, colorHex: String? = nil) {
        self.id = UUID()
        self.name = name
        self.displayOrder = displayOrder
        self.colorHex = colorHex
        self.isActive = true
        self.createdAt = Date()
    }
}
