import Foundation
import FirebaseAuth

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
    var currentCoachId: String?
    var currentUser: User?

    private var authStateListener: AuthStateDidChangeListenerHandle?

    private init() {}

    func login(email: String, password: String) async throws {
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            currentUser = result.user
            isAuthenticated = true
        } catch let error as NSError {
            switch error.code {
            case AuthErrorCode.wrongPassword.rawValue, AuthErrorCode.invalidEmail.rawValue:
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
    }

    func logout() throws {
        try Auth.auth().signOut()
        currentUser = nil
        currentCoachId = nil
        isAuthenticated = false
    }

    func setupAuthStateListener() {
        authStateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
                self?.isAuthenticated = user != nil
            }
        }
    }
}
