//
//  Coach.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class Coach {
    var id: UUID
    var firstName: String
    var lastName: String
    var email: String?
    var phone: String?
    var isActive: Bool
    var createdAt: Date

    @Relationship
    var assignedGroups: [Group] = []

    var fullName: String {
        "\(firstName) \(lastName)"
    }

    init(firstName: String, lastName: String, email: String? = nil, phone: String? = nil) {
        self.id = UUID()
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.phone = phone
        self.isActive = true
        self.createdAt = Date()
    }
}
