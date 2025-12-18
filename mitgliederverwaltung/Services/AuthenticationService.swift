//
//  AuthenticationService.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

enum AuthenticationError: LocalizedError {
    case invalidCredentials
    case userNotFound
    case accountDisabled

    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return String.localized("auth.error.invalidCredentials")
        case .userNotFound:
            return String.localized("auth.error.userNotFound")
        case .accountDisabled:
            return String.localized("auth.error.accountDisabled")
        }
    }
}

@Observable
@MainActor
final class AuthenticationService {
    static let shared = AuthenticationService()

    // MARK: - State
    private(set) var isAuthenticated: Bool = false
    private(set) var currentCoachId: UUID?

    // UserDefaults Keys
    private let isAuthenticatedKey = "auth.isAuthenticated"
    private let currentCoachIdKey = "auth.currentCoachId"

    // Hardcoded Test Credentials
    private let testEmail = "test@test.de"
    private let testPassword = "test"

    private init() {
        loadAuthState()
    }

    // MARK: - Public Methods

    func login(email: String, password: String, modelContext: ModelContext) throws -> Coach {
        // Hardcoded Authentication
        guard email.lowercased() == testEmail && password == testPassword else {
            throw AuthenticationError.invalidCredentials
        }

        let coach = try findOrCreateTestCoach(email: email, modelContext: modelContext)

        guard coach.isActive else {
            throw AuthenticationError.accountDisabled
        }

        isAuthenticated = true
        currentCoachId = coach.id
        saveAuthState()

        AppSettings.shared.selectedCoachId = coach.id

        return coach
    }

    func logout() {
        isAuthenticated = false
        currentCoachId = nil
        saveAuthState()
        AppSettings.shared.selectedCoachId = nil
    }

    func currentCoach(in modelContext: ModelContext) -> Coach? {
        guard let coachId = currentCoachId else { return nil }

        let descriptor = FetchDescriptor<Coach>(
            predicate: #Predicate { $0.id == coachId }
        )
        return try? modelContext.fetch(descriptor).first
    }

    func isCurrentUserAdmin(in modelContext: ModelContext) -> Bool {
        currentCoach(in: modelContext)?.isAdmin ?? false
    }

    // MARK: - Private Methods

    private func loadAuthState() {
        isAuthenticated = UserDefaults.standard.bool(forKey: isAuthenticatedKey)
        if let idString = UserDefaults.standard.string(forKey: currentCoachIdKey),
           let uuid = UUID(uuidString: idString) {
            currentCoachId = uuid
        }
    }

    private func saveAuthState() {
        UserDefaults.standard.set(isAuthenticated, forKey: isAuthenticatedKey)
        UserDefaults.standard.set(currentCoachId?.uuidString, forKey: currentCoachIdKey)
    }

    private func findOrCreateTestCoach(email: String, modelContext: ModelContext) throws -> Coach {
        let descriptor = FetchDescriptor<Coach>(
            predicate: #Predicate { $0.email == email }
        )

        if let existingCoach = try? modelContext.fetch(descriptor).first {
            return existingCoach
        }

        let newCoach = Coach(
            firstName: "Test",
            lastName: "Betreuer",
            email: email,
            isAdmin: true
        )
        modelContext.insert(newCoach)
        try? modelContext.save()

        return newCoach
    }
}
