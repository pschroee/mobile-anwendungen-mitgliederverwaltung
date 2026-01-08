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
        // App startet ohne Seed-Daten
        // Gruppen und Mitglieder werden vom Benutzer erstellt
        AppSettings.shared.hasCompletedInitialSetup = true
    }
}
