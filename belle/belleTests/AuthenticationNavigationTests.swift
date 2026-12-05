import XCTest
@testable import belle

@MainActor
final class AuthenticationNavigationTests: XCTestCase {

    var authViewModel: AuthViewModel!

    override func setUp() async throws {
        try await super.setUp()
        // Use mock service for testing (always succeeds for deterministic tests)
        let mockService = MockAuthenticationService.alwaysSucceeds()
        authViewModel = AuthViewModel(authenticationService: mockService)
    }

    override func tearDown() async throws {
        authViewModel = nil
        try await super.tearDown()
    }

    func testLoginNavigationFlow() async throws {
        // Given: Initially not signed in
        XCTAssertFalse(authViewModel.isSignedIn, "Should start with signed out state")
        XCTAssertNil(authViewModel.currentUser, "Should have no current user initially")

        // When: Sign in is triggered
        await authViewModel.signIn()

        // Then: Should be signed in
        XCTAssertTrue(authViewModel.isSignedIn, "Should be signed in after successful authentication")
        XCTAssertNotNil(authViewModel.currentUser, "Should have current user after sign in")
        XCTAssertFalse(authViewModel.isLoading, "Should not be loading after sign in completes")
        XCTAssertNil(authViewModel.errorMessage, "Should have no error after successful sign in")
    }

    func testStateSynchronizationAfterLogin() async throws {
        // Given: Start with signed out state using always-succeed mock
        let mockService = MockAuthenticationService.alwaysSucceeds()
        authViewModel = AuthViewModel(authenticationService: mockService)

        let initialState = authViewModel.isSignedIn
        XCTAssertFalse(initialState, "Should start signed out")

        // When: Sign in completes successfully
        await authViewModel.signIn()

        // Allow some time for state synchronization
        try await Task.sleep(nanoseconds: 200_000_000) // 0.2 seconds

        // Then: State should be synchronized
        XCTAssertEqual(authViewModel.isSignedIn, mockService.isSignedIn, "AuthViewModel state should match service state")
        XCTAssertEqual(authViewModel.currentUser?.id, mockService.currentUser?.id, "Current user should match service user")
    }

    func testSignOutFlow() async throws {
        // Given: User is signed in
        await authViewModel.signIn()
        XCTAssertTrue(authViewModel.isSignedIn, "Should be signed in initially")

        // When: Sign out is triggered
        await authViewModel.signOut()

        // Then: Should be signed out
        XCTAssertFalse(authViewModel.isSignedIn, "Should be signed out after sign out")
        XCTAssertNil(authViewModel.currentUser, "Should have no current user after sign out")
        XCTAssertFalse(authViewModel.isLoading, "Should not be loading after sign out completes")
    }
}