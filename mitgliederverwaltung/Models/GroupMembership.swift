//
//  GroupMembership.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class GroupMembership {
    var id: UUID
    var startDate: Date
    var endDate: Date?
    var notes: String?

    var swimmer: Swimmer?
    var group: Group?

    var isActive: Bool {
        endDate == nil
    }

    init(swimmer: Swimmer, group: Group, startDate: Date = Date()) {
        self.id = UUID()
        self.swimmer = swimmer
        self.group = group
        self.startDate = startDate
    }
}
