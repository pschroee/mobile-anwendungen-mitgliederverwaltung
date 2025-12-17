//
//  SeedDataService.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@MainActor
final class SeedDataService {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func seedInitialDataIfNeeded() {
        guard !AppSettings.shared.hasCompletedInitialSetup else { return }

        seedGroups()
        seedBadges()

        AppSettings.shared.hasCompletedInitialSetup = true
    }

    private func seedGroups() {
        let groups = [
            ("Seepferdchen", "#4FC3F7", 1),
            ("Bronze", "#CD7F32", 2),
            ("Silber", "#C0C0C0", 3),
            ("Gold", "#FFD700", 4)
        ]

        for (name, color, order) in groups {
            let group = Group(name: name, displayOrder: order, colorHex: color)
            modelContext.insert(group)
        }

        try? modelContext.save()
    }

    private func seedBadges() {
        let badges = [
            ("Seepferdchen", "Erstes Schwimmabzeichen", "figure.pool.swim", 1),
            ("Bronze", "Deutsches Schwimmabzeichen Bronze", "medal.fill", 2),
            ("Silber", "Deutsches Schwimmabzeichen Silber", "medal.fill", 3),
            ("Gold", "Deutsches Schwimmabzeichen Gold", "medal.fill", 4),
            ("Pirat", "Schwimmabzeichen Pirat", "flag.fill", 5),
            ("Totenkopf", "Schwimmabzeichen Totenkopf", "star.fill", 6)
        ]

        for (name, description, icon, order) in badges {
            let badge = Badge(name: name, description: description, iconName: icon, displayOrder: order)
            modelContext.insert(badge)
        }

        try? modelContext.save()
    }
}
