//
//  Member.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class Member {
    var id: UUID
    var firstName: String
    var lastName: String
    var gender: Gender
    var birthDate: Date?
    var hasClubMembership: Bool
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \GroupMembership.member)
    var groupMemberships: [GroupMembership] = []

    @Relationship(deleteRule: .cascade, inverse: \Attendance.member)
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

    var age: Int? {
        guard let birthDate else { return nil }
        let calendar = Calendar.current
        let ageComponents = calendar.dateComponents([.year], from: birthDate, to: Date())
        return ageComponents.year
    }

    init(firstName: String, lastName: String, gender: Gender, birthDate: Date? = nil, hasClubMembership: Bool = false) {
        self.id = UUID()
        self.firstName = firstName
        self.lastName = lastName
        self.gender = gender
        self.birthDate = birthDate
        self.hasClubMembership = hasClubMembership
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}
