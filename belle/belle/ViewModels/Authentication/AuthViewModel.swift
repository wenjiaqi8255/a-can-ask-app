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
        if let authenticationService {
            self.authenticationService = authenticationService
        } else {
            #if DEBUG
            self.authenticationService = DemoModeConfig.isActive
                ? MockAuthenticationService(delay: 0.1, isSignedIn: true)
                : AuthenticationService()
            #else
            self.authenticationService = AuthenticationService()
            #endif
        }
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

        // Push the service's restored state immediately; don't wait for the 0.5s timer tick.
        updateStateFromService()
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
        // Update state from the authentication service (synchronous, we're already on MainActor)
        let newIsSignedIn = authenticationService.isSignedIn
        let newCurrentUser = authenticationService.currentUser
        let newState = authenticationService.authenticationState

        // Only update if values have changed to avoid unnecessary UI updates
        if isSignedIn != newIsSignedIn {
            isSignedIn = newIsSignedIn
        }

        if currentUser?.id != newCurrentUser?.id {
            currentUser = newCurrentUser
        }

        // Handle authentication state changes
        switch newState {
        case .signingIn:
            if !isLoading {
                isLoading = true
                clearError()
            }
        case .signedIn:
            if isLoading {
                isLoading = false
                clearError()
            }
        case .signedOut:
            if isLoading {
                isLoading = false
                clearError()
            }
        case .error(let error):
            if isLoading {
                isLoading = false
                showError(error.localizedDescription)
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
    /// When true, signIn() will always succeed (for deterministic testing)
    var shouldSucceed: Bool = true

    init(delay: TimeInterval = 1.0, isSignedIn: Bool = false) {
        self.delay = delay
        if isSignedIn {
            self.currentUser = User(
                id: "mock-user-123",
                preferredLanguage: "en",
                notificationsEnabled: true
            )
            self.isSignedIn = true
            self.authenticationState = .signedIn
        }
    }

    /// Creates a mock service that always succeeds
    static func alwaysSucceeds() -> MockAuthenticationService {
        let service = MockAuthenticationService(delay: 0.1)
        service.shouldSucceed = true
        return service
    }

    /// Creates a mock service that always fails
    static func alwaysFails() -> MockAuthenticationService {
        let service = MockAuthenticationService(delay: 0.1)
        service.shouldSucceed = false
        return service
    }

    func signIn() async throws {
        authenticationState = .signingIn

        // Simulate network delay
        try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))

        // Controlled failure for deterministic testing
        if !shouldSucceed {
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