//
//  Swimmer.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class Swimmer {
    var id: UUID
    var firstName: String
    var lastName: String
    var gender: Gender
    var hasClubMembership: Bool
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \BadgeAward.swimmer)
    var badgeAwards: [BadgeAward] = []

    @Relationship(deleteRule: .cascade, inverse: \GroupMembership.swimmer)
    var groupMemberships: [GroupMembership] = []

    @Relationship(deleteRule: .cascade, inverse: \Attendance.swimmer)
    var attendanceRecords: [Attendance] = []

    var fullName: String {
        "\(firstName) \(lastName)"
    }

    var currentGroup: Group? {
        groupMemberships
            .filter { $0.endDate == nil }
            .sorted { $0.startDate > $1.startDate }
            .first?.group
    }

    var earnedBadges: [Badge] {
        badgeAwards.compactMap { $0.badge }
    }

    init(firstName: String, lastName: String, gender: Gender, hasClubMembership: Bool = false) {
        self.id = UUID()
        self.firstName = firstName
        self.lastName = lastName
        self.gender = gender
        self.hasClubMembership = hasClubMembership
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}
