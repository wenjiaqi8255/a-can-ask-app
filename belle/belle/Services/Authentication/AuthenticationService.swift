import Foundation
import AuthenticationServices
import Combine

protocol AuthenticationServiceProtocol: ObservableObject {
    var isSignedIn: Bool { get }
    var currentUser: User? { get }
    var authenticationState: AuthenticationState { get }

    func signIn() async throws
    func signOut() async throws
    func restoreSession() async -> Bool
}

class AuthenticationService: AuthenticationServiceProtocol, ObservableObject {

    @Published var isSignedIn: Bool = false
    @Published var currentUser: User?
    @Published var authenticationState: AuthenticationState = .signedOut

    private let keychainService: KeychainServiceProtocol
    private var cancellables = Set<AnyCancellable>()

    // Key constants
    private let userKey = "com.belle.auth.user"
    private let credentialKey = "com.belle.auth.credential"

    init(keychainService: KeychainServiceProtocol = KeychainService()) {
        self.keychainService = keychainService
        setupObservers()
    }

    // Ensure published properties are updated on main actor
    @MainActor
    private func updateSignedInState(_ isSignedIn: Bool, user: User? = nil, state: AuthenticationState = .signedIn) {
        self.isSignedIn = isSignedIn
        self.currentUser = user
        self.authenticationState = state
    }

    func signIn() async throws {
        await updateSignedInState(false, state: .signingIn)

        do {
            let credential = try await performAppleIDSignIn()

            // Create user from credential
            let user = User(
                id: credential.user,
                email: credential.email,
                name: credential.fullName?.formatted()
            )

            // Store user and credential securely
            try keychainService.store(user, forKey: userKey)

            if let credentialData = credential.identityToken {
                try keychainService.store(credentialData.base64EncodedString(), forKey: credentialKey)
            }

            // Update state
            await updateSignedInState(true, user: user, state: .signedIn)

        } catch {
            await updateSignedInState(false, state: .signedOut)
            throw AuthenticationError.signInFailed(error)
        }
    }

    func signOut() async throws {
        do {
            // Delete stored credentials
            try keychainService.delete(forKey: userKey)
            try keychainService.delete(forKey: credentialKey)

            // Update state
            await updateSignedInState(false, state: .signedOut)

        } catch {
            throw AuthenticationError.signOutFailed(error)
        }
    }

    func restoreSession() async -> Bool {
        do {
            // Try to retrieve stored user
            guard let storedUser: User = try keychainService.retrieve(User.self, forKey: userKey) else {
                return false
            }

            // Validate credential still exists
            guard let credentialString: String = try keychainService.retrieve(String.self, forKey: credentialKey) else {
                // User exists but credential is missing, sign out
                try await signOut()
                return false
            }

            // Restore session
            await updateSignedInState(true, user: storedUser, state: .signedIn)

            return true

        } catch {
            await updateSignedInState(false, state: .signedOut)
            return false
        }
    }

    private func performAppleIDSignIn() async throws -> ASAuthorizationAppleIDCredential {
        return try await withCheckedThrowingContinuation { continuation in
            let request = ASAuthorizationAppleIDProvider().createRequest()
            request.requestedScopes = [.fullName, .email]

            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = AppleIDDelegate(continuation: continuation)
            controller.performRequests()
        }
    }

    private func setupObservers() {
        $authenticationState
            .receive(on: RunLoop.main)
            .sink { [weak self] state in
                self?.isSignedIn = (state == .signedIn)
            }
            .store(in: &cancellables)
    }
}

// MARK: - Supporting Types

enum AuthenticationState {
    case signedOut
    case signingIn
    case signedIn
    case error(Error)
}

enum AuthenticationError: LocalizedError {
    case signInFailed(Error)
    case signOutFailed(Error)
    case credentialRevoked
    case networkError
    case systemError

    var errorDescription: String? {
        switch self {
        case .signInFailed(let error):
            return "Sign in failed: \(error.localizedDescription)"
        case .signOutFailed(let error):
            return "Sign out failed: \(error.localizedDescription)"
        case .credentialRevoked:
            return "Your session has expired. Please sign in again."
        case .networkError:
            return "Network connection error. Please check your internet connection."
        case .systemError:
            return "A system error occurred. Please try again."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .signInFailed:
            return "Please try signing in again."
        case .signOutFailed:
            return "Please try signing out again."
        case .credentialRevoked:
            return "Please sign in again to continue."
        case .networkError:
            return "Please check your internet connection and try again."
        case .systemError:
            return "Please restart the app and try again."
        }
    }
}

// MARK: - Apple ID Delegate

private class AppleIDDelegate: NSObject, ASAuthorizationControllerDelegate {
    private let continuation: CheckedContinuation<ASAuthorizationAppleIDCredential, Error>

    init(continuation: CheckedContinuation<ASAuthorizationAppleIDCredential, Error>) {
        self.continuation = continuation
        super.init()
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        if let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential {
            continuation.resume(returning: appleIDCredential)
        } else {
            continuation.resume(throwing: AuthenticationError.systemError)
        }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        continuation.resume(throwing: error)
    }
}

// MARK: - PersonNameComponents Extension

extension PersonNameComponents {
    func formatted() -> String? {
        let formatter = PersonNameComponentsFormatter()
        formatter.style = .short
        return formatter.string(from: self)
    }
}