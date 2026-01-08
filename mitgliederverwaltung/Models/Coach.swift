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
    var email: String?
    var phone: String?
    var isAdmin: Bool
    var isActive: Bool
    var createdAt: Date
    var assignedGroupIds: [String]
    var assignedGroupsTombstones: [String]

    var fullName: String { "\(firstName) \(lastName)" }
    var canLogin: Bool { email != nil && isActive }

    init(id: String? = nil, firstName: String, lastName: String, email: String? = nil, phone: String? = nil, isAdmin: Bool = false, isActive: Bool = true, createdAt: Date = Date(), assignedGroupIds: [String] = [], assignedGroupsTombstones: [String] = []) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.phone = phone
        self.isAdmin = isAdmin
        self.isActive = isActive
        self.createdAt = createdAt
        self.assignedGroupIds = assignedGroupIds
        self.assignedGroupsTombstones = assignedGroupsTombstones
    }
}
