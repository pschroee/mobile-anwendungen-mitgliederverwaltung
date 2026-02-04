import Foundation
import FirebaseAuth
import FirebaseCore

enum AuthError: Error, LocalizedError {
    case invalidCredentials
    case userNotFound
    case accountDisabled
    case networkError
    case unknown(Error)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials: return "Invalid email or password"
        case .userNotFound: return "User not found"
        case .accountDisabled: return "Account is disabled"
        case .networkError: return "Network error"
        case .unknown(let error): return error.localizedDescription
        }
    }
}

@Observable
@MainActor
class AuthService {
    static let shared = AuthService()

    var isAuthenticated: Bool = false
    var isLoadingCoach: Bool = false
    var currentUser: User?
    var currentCoach: Coach?

    private var authStateListener: AuthStateDidChangeListenerHandle?

    private init() {}

    var currentCoachId: String? {
        currentUser?.uid
    }

    func login(email: String, password: String) async throws {
        // Step 1: Authenticate with Firebase Auth
        let result: AuthDataResult
        do {
            result = try await Auth.auth().signIn(withEmail: email, password: password)
        } catch let error as NSError {
            print("Firebase Auth Error - Code: \(error.code), Domain: \(error.domain), Description: \(error.localizedDescription)")
            switch error.code {
            case AuthErrorCode.wrongPassword.rawValue, AuthErrorCode.invalidEmail.rawValue, AuthErrorCode.invalidCredential.rawValue:
                throw AuthError.invalidCredentials
            case AuthErrorCode.userNotFound.rawValue:
                throw AuthError.userNotFound
            case AuthErrorCode.userDisabled.rawValue:
                throw AuthError.accountDisabled
            case AuthErrorCode.networkError.rawValue:
                throw AuthError.networkError
            default:
                throw AuthError.unknown(error)
            }
        }

        currentUser = result.user
        isAuthenticated = true

        // Step 3: Load or create coach document
        await loadOrCreateCoach()
    }

    func logout() throws {
        try Auth.auth().signOut()
        currentUser = nil
        currentCoach = nil
        isAuthenticated = false
    }

    private var emulatorConfigured = false

    func setupAuthStateListener() {
        configureAuthEmulator()

        authStateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
                self?.isAuthenticated = user != nil
                if user != nil {
                    await self?.loadOrCreateCoach()
                } else {
                    self?.currentCoach = nil
                }
            }
        }
    }

    /// Reconfigure Firebase completely (resets Auth and Firestore)
    func reconfigureFirebase() async {
        // Remove auth state listener
        if let listener = authStateListener {
            Auth.auth().removeStateDidChangeListener(listener)
            authStateListener = nil
        }

        // Reset state
        currentUser = nil
        currentCoach = nil
        isAuthenticated = false
        emulatorConfigured = false

        // Delete and recreate Firebase app
        await withCheckedContinuation { continuation in
            FirebaseApp.app()?.delete { _ in
                FirebaseApp.configure()
                continuation.resume()
            }
        }

        // Reconfigure services
        FirebaseService.shared.reconfigure()
        configureAuthEmulator()

        // Re-add auth state listener
        authStateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
                self?.isAuthenticated = user != nil
                if user != nil {
                    await self?.loadOrCreateCoach()
                } else {
                    self?.currentCoach = nil
                }
            }
        }
    }

    private func configureAuthEmulator() {
        if FirebaseService.useEmulator && !emulatorConfigured {
            // Use Firebase Emulator for local development
            // Start emulator with: firebase emulators:start --only firestore,auth
            Auth.auth().useEmulator(withHost: "localhost", port: 9099)
            emulatorConfigured = true
            print("[Auth] Using local emulator at localhost:9099")
        } else if !FirebaseService.useEmulator {
            print("[Auth] Using production Firebase")
        }
    }

    private func loadOrCreateCoach() async {
        guard let uid = currentUser?.uid, let email = currentUser?.email else { return }

        isLoadingCoach = true
        defer { isLoadingCoach = false }

        do {
            if let coach = try await FirebaseService.shared.getCoach(byId: uid) {
                currentCoach = coach
            } else {
                // Create new coach with isOnboarded = false
                let newCoach = Coach(
                    id: uid,
                    email: email,
                    isOnboarded: false
                )
                try await FirebaseService.shared.saveCoach(newCoach)
                currentCoach = newCoach
            }
        } catch {
            print("Error loading/creating coach: \(error)")
            // On error, sign out so user can access login screen to change settings
            try? Auth.auth().signOut()
            currentUser = nil
            currentCoach = nil
            isAuthenticated = false
        }
    }

    func completeOnboarding(firstName: String, lastName: String) async throws {
        guard var coach = currentCoach else {
            throw AuthError.unknown(NSError(domain: "AuthService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No coach loaded"]))
        }
        coach.firstName = firstName
        coach.lastName = lastName
        coach.isOnboarded = true
        try await FirebaseService.shared.saveCoach(coach)
        currentCoach = coach
    }
}
