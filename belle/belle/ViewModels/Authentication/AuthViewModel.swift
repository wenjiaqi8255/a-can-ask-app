import Foundation
import AuthenticationServices
import Combine

@MainActor
class AuthViewModel: ObservableObject {

    @Published var isSignedIn: Bool = false
    @Published var currentUser: User?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var showingError: Bool = false

    private let authenticationService: AuthenticationServiceProtocol
    private var cancellables = Set<AnyCancellable>()

    init(authenticationService: AuthenticationServiceProtocol? = nil) {
        self.authenticationService = authenticationService ?? AuthenticationService()
        setupBindings()
    }

    func signIn() async {
        isLoading = true
        errorMessage = nil

        do {
            try await authenticationService.signIn()
        } catch {
            showError(error.localizedDescription)
        }

        isLoading = false
    }

    func signOut() async {
        isLoading = true
        errorMessage = nil

        do {
            try await authenticationService.signOut()
        } catch {
            showError(error.localizedDescription)
        }

        isLoading = false
    }

    func restoreSession() async {
        isLoading = true

        let restored = await authenticationService.restoreSession()

        if !restored {
            // Clear any partial state if restoration failed
            currentUser = nil
            isSignedIn = false
        }

        isLoading = false
    }

    func clearError() {
        errorMessage = nil
        showingError = false
    }

    private func setupBindings() {
        // Bind to authentication service state
        authenticationService.$isSignedIn
            .receive(on: RunLoop.main)
            .assign(to: &$isSignedIn)

        authenticationService.$currentUser
            .receive(on: RunLoop.main)
            .assign(to: &$currentUser)

        // Handle authentication state changes
        authenticationService.$authenticationState
            .receive(on: RunLoop.main)
            .sink { [weak self] state in
                switch state {
                case .signingIn:
                    self?.isLoading = true
                    self?.clearError()
                case .signedIn:
                    self?.isLoading = false
                    self?.clearError()
                case .signedOut:
                    self?.isLoading = false
                    self?.clearError()
                case .error(let error):
                    self?.isLoading = false
                    self?.showError(error.localizedDescription)
                }
            }
            .store(in: &cancellables)
    }

    private func showError(_ message: String) {
        errorMessage = message
        showingError = true
    }
}

// MARK: - Mock Authentication Service for Testing

class MockAuthenticationService: AuthenticationServiceProtocol {

    @Published var isSignedIn: Bool = false
    @Published var currentUser: User?
    @Published var authenticationState: AuthenticationState = .signedOut

    private let delay: TimeInterval

    init(delay: TimeInterval = 1.0) {
        self.delay = delay
    }

    func signIn() async throws {
        authenticationState = .signingIn

        // Simulate network delay
        try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))

        // Simulate random failure for testing (20% chance)
        if Bool.random() {
            throw AuthenticationError.signInFailed(NSError(domain: "MockError", code: 401))
        }

        let mockUser = User(
            id: "mock-user-123",
            email: "test@example.com",
            name: "Test User"
        )

        currentUser = mockUser
        isSignedIn = true
        authenticationState = .signedIn
    }

    func signOut() async throws {
        authenticationState = .signingIn

        try await Task.sleep(nanoseconds: UInt64(0.5 * 1_000_000_000))

        currentUser = nil
        isSignedIn = false
        authenticationState = .signedOut
    }

    func restoreSession() async -> Bool {
        // Simulate existing session
        currentUser = User(
            id: "mock-user-123",
            email: "test@example.com",
            name: "Test User"
        )
        isSignedIn = true
        authenticationState = .signedIn
        return true
    }
}