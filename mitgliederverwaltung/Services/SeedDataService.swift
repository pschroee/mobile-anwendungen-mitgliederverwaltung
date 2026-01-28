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
        // App starts without seed data
        // Groups and members are created by the user
        AppSettings.shared.hasCompletedInitialSetup = true
    }
}
