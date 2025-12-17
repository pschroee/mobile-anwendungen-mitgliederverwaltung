//
//  BadgeAward.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class BadgeAward {
    var id: UUID
    var awardDate: Date
    var notes: String?

    var swimmer: Swimmer?
    var badge: Badge?

    init(swimmer: Swimmer, badge: Badge, awardDate: Date = Date()) {
        self.id = UUID()
        self.swimmer = swimmer
        self.badge = badge
        self.awardDate = awardDate
    }
}
