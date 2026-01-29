import XCTest
import Combine
@testable import belle

final class AuthViewModelTests: XCTestCase {

    var authViewModel: AuthViewModel!
    var mockAuthService: MockAuthenticationService!
    var cancellables: Set<AnyCancellable>!

    override func setUpWithError() throws {
        mockAuthService = MockAuthenticationService(delay: 0.1) // Fast for testing
        authViewModel = AuthViewModel(authenticationService: mockAuthService)
        cancellables = Set<AnyCancellable>()
    }

    override func tearDownWithError() throws {
        cancellables.removeAll()
    }

    func testInitialState() {
        XCTAssertFalse(authViewModel.isSignedIn)
        XCTAssertNil(authViewModel.currentUser)
        XCTAssertFalse(authViewModel.isLoading)
        XCTAssertNil(authViewModel.errorMessage)
        XCTAssertFalse(authViewModel.showingError)
    }

    func testSuccessfulSignIn() async throws {
        // Set up expectation
        let expectation = XCTestExpectation(description: "Sign in completes")

        authViewModel.$isSignedIn
            .dropFirst() // Skip initial value
            .sink { isSignedIn in
                if isSignedIn {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)

        // Perform sign in
        await authViewModel.signIn()

        await fulfillment(of: [expectation], timeout: 5.0)

        // Verify results
        XCTAssertTrue(authViewModel.isSignedIn)
        XCTAssertNotNil(authViewModel.currentUser)
        XCTAssertFalse(authViewModel.isLoading)
        XCTAssertNil(authViewModel.errorMessage)
        XCTAssertFalse(authViewModel.showingError)
    }

    func testFailedSignIn() async throws {
        // Configure mock to always fail
        mockAuthService = MockAuthenticationService(delay: 0.1)
        mockAuthService.signIn = {
            self.mockAuthService.authenticationState = .signingIn
            try await Task.sleep(nanoseconds: UInt64(0.1 * 1_000_000_000))
            throw AuthenticationError.signInFailed(NSError(domain: "TestError", code: 401))
        }
        authViewModel = AuthViewModel(authenticationService: mockAuthService)

        // Set up expectation
        let expectation = XCTestExpectation(description: "Sign in fails")

        authViewModel.$showingError
            .dropFirst()
            .sink { showingError in
                if showingError {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)

        // Perform sign in
        await authViewModel.signIn()

        await fulfillment(of: [expectation], timeout: 5.0)

        // Verify error state
        XCTAssertFalse(authViewModel.isSignedIn)
        XCTAssertNil(authViewModel.currentUser)
        XCTAssertFalse(authViewModel.isLoading)
        XCTAssertNotNil(authViewModel.errorMessage)
        XCTAssertTrue(authViewModel.showingError)
    }

    func testSignOut() async throws {
        // First sign in
        await authViewModel.signIn()
        XCTAssertTrue(authViewModel.isSignedIn)

        // Set up expectation for sign out
        let expectation = XCTestExpectation(description: "Sign out completes")

        authViewModel.$isSignedIn
            .dropFirst() // Skip true value from sign in
            .sink { isSignedIn in
                if !isSignedIn {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)

        // Perform sign out
        await authViewModel.signOut()

        await fulfillment(of: [expectation], timeout: 5.0)

        // Verify sign out results
        XCTAssertFalse(authViewModel.isSignedIn)
        XCTAssertNil(authViewModel.currentUser)
        XCTAssertFalse(authViewModel.isLoading)
    }

    func testClearError() {
        // Set an error state
        authViewModel.errorMessage = "Test error"
        authViewModel.showingError = true

        // Clear error
        authViewModel.clearError()

        // Verify error is cleared
        XCTAssertNil(authViewModel.errorMessage)
        XCTAssertFalse(authViewModel.showingError)
    }

    func testRestoreSession() async throws {
        // Mock a successful restoration
        let expectation = XCTestExpectation(description: "Session restoration completes")

        authViewModel.$isSignedIn
            .dropFirst()
            .sink { isSignedIn in
                if isSignedIn {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)

        // Perform session restoration
        await authViewModel.restoreSession()

        await fulfillment(of: [expectation], timeout: 5.0)

        // Verify restoration worked
        XCTAssertTrue(authViewModel.isSignedIn)
        XCTAssertNotNil(authViewModel.currentUser)
    }

    func testLoadingStateDuringSignIn() async throws {
        // Set up expectation for loading state
        let loadingExpectation = XCTestExpectation(description: "Loading state changes")
        var loadingEvents: [Bool] = []

        authViewModel.$isLoading
            .sink { isLoading in
                loadingEvents.append(isLoading)
                if loadingEvents.count >= 3 { // false -> true -> false
                    loadingExpectation.fulfill()
                }
            }
            .store(in: &cancellables)

        // Perform sign in
        await authViewModel.signIn()

        await fulfillment(of: [loadingExpectation], timeout: 5.0)

        // Verify loading state sequence
        XCTAssertEqual(loadingEvents.count, 3)
        XCTAssertFalse(loadingEvents[0]) // Initial state
        XCTAssertTrue(loadingEvents[1])  // During sign in
        XCTAssertFalse(loadingEvents[2]) // After sign in completes
    }
}