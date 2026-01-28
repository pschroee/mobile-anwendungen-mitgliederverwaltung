//
//  Coach.swift
//  mitgliederverwaltung
//

import Foundation
import FirebaseFirestore

struct Coach: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var firstName: String
    var lastName: String
    var email: String
    var isActive: Bool
    var isOnboarded: Bool
    var createdAt: Date
    var assignedGroupIds: [String]
    var assignedGroupsTombstones: [String]

    var fullName: String { "\(firstName) \(lastName)" }

    /// Display name: fullName if onboarded, otherwise email
    var displayName: String {
        isOnboarded ? fullName : email
    }

    init(
        id: String? = nil,
        firstName: String = "",
        lastName: String = "",
        email: String,
        isActive: Bool = true,
        isOnboarded: Bool = false,
        createdAt: Date = Date(),
        assignedGroupIds: [String] = [],
        assignedGroupsTombstones: [String] = []
    ) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.isActive = isActive
        self.isOnboarded = isOnboarded
        self.createdAt = createdAt
        self.assignedGroupIds = assignedGroupIds
        self.assignedGroupsTombstones = assignedGroupsTombstones
    }
}
