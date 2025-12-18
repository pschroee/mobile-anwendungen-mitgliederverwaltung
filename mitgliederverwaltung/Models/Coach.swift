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

    // Auth-Properties
    var passwordHash: String?
    var isAdmin: Bool

    @Relationship
    var assignedGroups: [Group] = []

    var fullName: String {
        "\(firstName) \(lastName)"
    }

    var canLogin: Bool {
        email != nil && !email!.isEmpty
    }

    init(firstName: String, lastName: String, email: String? = nil, phone: String? = nil, isAdmin: Bool = false) {
        self.id = UUID()
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.phone = phone
        self.isActive = true
        self.isAdmin = isAdmin
        self.passwordHash = nil
        self.createdAt = Date()
    }
}
