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

    var member: Member?
    var group: Group?

    var isActive: Bool {
        endDate == nil
    }

    init(member: Member, group: Group, startDate: Date = Date()) {
        self.id = UUID()
        self.member = member
        self.group = group
        self.startDate = startDate
    }
}
