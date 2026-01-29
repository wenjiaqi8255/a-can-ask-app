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

    private let authenticationService: any AuthenticationServiceProtocol
    private var cancellables = Set<AnyCancellable>()

    init(authenticationService: (any AuthenticationServiceProtocol)? = nil) {
        self.authenticationService = authenticationService ?? AuthenticationService()
        setupBindings()
    }

    func signIn() async {
        isLoading = true
        errorMessage = nil

        do {
            try await authenticationService.signIn()
            // Manually trigger state update after successful sign in
            updateStateFromService()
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
            // Manually trigger state update after successful sign out
            updateStateFromService()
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
        // Since we're dealing with protocol types, we'll use observation pattern
        // with immediate state sync and proper change notification

        // Initial state sync
        updateStateFromService()

        // Set up periodic checking with debouncing to avoid excessive updates
        Timer.publish(every: 0.5, on: .main, in: .common)
            .autoconnect()
            .debounce(for: .milliseconds(100), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateStateFromService()
            }
            .store(in: &cancellables)
    }

    private func updateStateFromService() {
        Task { @MainActor in
            // Update state from the authentication service
            let newIsSignedIn = authenticationService.isSignedIn
            let newCurrentUser = authenticationService.currentUser
            let newState = authenticationService.authenticationState

            // Only update if values have changed to avoid unnecessary UI updates
            if self.isSignedIn != newIsSignedIn {
                self.isSignedIn = newIsSignedIn
            }

            if self.currentUser?.id != newCurrentUser?.id {
                self.currentUser = newCurrentUser
            }

            // Handle authentication state changes
            switch newState {
            case .signingIn:
                if !self.isLoading {
                    self.isLoading = true
                    self.clearError()
                }
            case .signedIn:
                if self.isLoading {
                    self.isLoading = false
                    self.clearError()
                }
            case .signedOut:
                if self.isLoading {
                    self.isLoading = false
                    self.clearError()
                }
            case .error(let error):
                if self.isLoading {
                    self.isLoading = false
                    self.showError(error.localizedDescription)
                }
            }
        }
    }

    func showError(_ message: String) {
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
            preferredLanguage: "en",
            notificationsEnabled: true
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
            preferredLanguage: "en",
            notificationsEnabled: true
        )
        isSignedIn = true
        authenticationState = .signedIn
        return true
    }
}