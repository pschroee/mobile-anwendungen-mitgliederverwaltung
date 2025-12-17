//
//  Badge.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class Badge {
    var id: UUID
    var name: String
    var badgeDescription: String?
    var iconName: String?
    var displayOrder: Int
    var isActive: Bool
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \BadgeAward.badge)
    var awards: [BadgeAward] = []

    init(name: String, description: String? = nil, iconName: String? = nil, displayOrder: Int = 0) {
        self.id = UUID()
        self.name = name
        self.badgeDescription = description
        self.iconName = iconName
        self.displayOrder = displayOrder
        self.isActive = true
        self.createdAt = Date()
    }
}
