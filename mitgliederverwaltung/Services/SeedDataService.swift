//
//  SeedDataService.swift
//  mitgliederverwaltung
//

import Foundation

@MainActor
final class SeedDataService {
    static let shared = SeedDataService()

    private init() {}

    func seedInitialDataIfNeeded() {
        // App startet ohne Seed-Daten
        // Gruppen und Mitglieder werden vom Benutzer erstellt
        AppSettings.shared.hasCompletedInitialSetup = true
    }
}
