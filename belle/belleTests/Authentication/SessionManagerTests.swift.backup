import XCTest
@testable import belle

final class SessionManagerTests: XCTestCase {

    var sessionManager: SessionManager!
    var mockKeychainService: MockKeychainService!

    override func setUpWithError() throws {
        mockKeychainService = MockKeychainService()
        sessionManager = SessionManager(keychainService: mockKeychainService)
    }

    override func tearDownWithError() throws {
        // Clean up
        try? sessionManager.endSession()
    }

    func testInitialState() {
        XCTAssertFalse(sessionManager.isSessionActive)
        XCTAssertNil(sessionManager.sessionExpiryDate)
        XCTAssertEqual(sessionManager.sessionTimeout, 30 * 60) // 30 minutes
    }

    func testStartSession() async throws {
        let userId = "test-user-123"

        await sessionManager.startSession(for: userId)

        // Verify session state
        XCTAssertTrue(sessionManager.isSessionActive)
        XCTAssertNotNil(sessionManager.sessionExpiryDate)

        // Verify session data was stored
        let sessionData: SessionData? = try mockKeychainService.retrieve(SessionData.self, forKey: sessionManager.sessionKey)
        XCTAssertNotNil(sessionData)
        XCTAssertEqual(sessionData?.userId, userId)
        XCTAssertNotNil(sessionData?.expiryDate)
        XCTAssertTrue(sessionData?.expiryDate.timeIntervalSinceNow ?? 0 > 0)
    }

    func testSessionExpiry() async throws {
        let userId = "test-user-123"

        // Start session with short timeout
        sessionManager.sessionTimeout = 0.1 // 0.1 seconds for testing
        await sessionManager.startSession(for: userId)

        XCTAssertTrue(sessionManager.isSessionActive)

        // Wait for session to expire
        try await Task.sleep(nanoseconds: UInt64(0.2 * 1_000_000_000)) // 0.2 seconds

        // Check session validity
        let isValid = await sessionManager.checkSessionValidity()
        XCTAssertFalse(isValid)
        XCTAssertFalse(sessionManager.isSessionActive)
        XCTAssertNil(sessionManager.sessionExpiryDate)
    }

    func testExtendSession() async throws {
        let userId = "test-user-123"

        // Start session with short timeout
        sessionManager.sessionTimeout = 0.2 // 0.2 seconds
        await sessionManager.startSession(for: userId)

        let originalExpiryDate = sessionManager.sessionExpiryDate
        XCTAssertNotNil(originalExpiryDate)

        // Extend session
        await sessionManager.extendSession()

        // Verify session was extended
        XCTAssertNotNil(sessionManager.sessionExpiryDate)
        XCTAssertTrue(sessionManager.sessionExpiryDate! > originalExpiryDate!)
    }

    func testEndSession() async throws {
        let userId = "test-user-123"

        // Start session
        await sessionManager.startSession(for: userId)
        XCTAssertTrue(sessionManager.isSessionActive)

        // End session
        await sessionManager.endSession()

        // Verify session is cleared
        XCTAssertFalse(sessionManager.isSessionActive)
        XCTAssertNil(sessionManager.sessionExpiryDate)

        // Verify session data was deleted
        let sessionData: SessionData? = try mockKeychainService.retrieve(SessionData.self, forKey: sessionManager.sessionKey)
        XCTAssertNil(sessionData)
    }

    func testCheckSessionValidityForValidSession() async throws {
        let userId = "test-user-123"

        // Start session
        sessionManager.sessionTimeout = 10 // 10 seconds
        await sessionManager.startSession(for: userId)

        // Check validity immediately
        let isValid = await sessionManager.checkSessionValidity()
        XCTAssertTrue(isValid)
        XCTAssertTrue(sessionManager.isSessionActive)
    }

    func testCheckSessionValidityForExpiredSession() async throws {
        let userId = "test-user-123"

        // Manually create expired session data
        let expiredSessionData = SessionData(
            userId: userId,
            startTime: Date().addingTimeInterval(-60),
            expiryDate: Date().addingTimeInterval(-30), // Expired 30 seconds ago
            lastActivity: Date().addingTimeInterval(-30)
        )

        try mockKeychainService.store(expiredSessionData, forKey: sessionManager.sessionKey)

        // Check validity
        let isValid = await sessionManager.checkSessionValidity()
        XCTAssertFalse(isValid)
        XCTAssertFalse(sessionManager.isSessionActive)
    }

    func testCheckSessionValidityForNonExistentSession() async throws {
        // Check validity with no session
        let isValid = await sessionManager.checkSessionValidity()
        XCTAssertFalse(isValid)
        XCTAssertFalse(sessionManager.isSessionActive)
    }
}

// MARK: - Mock Keychain Service for Testing

class MockKeychainService: KeychainServiceProtocol {
    private var storage: [String: Data] = [:]

    func store<T: Codable>(_ object: T, forKey key: String) throws {
        let data = try JSONEncoder().encode(object)
        storage[key] = data
    }

    func retrieve<T: Codable>(_ type: T.Type, forKey key: String) throws -> T? {
        guard let data = storage[key] else { return nil }
        return try JSONDecoder().decode(type, from: data)
    }

    func delete(forKey key: String) throws {
        storage.removeValue(forKey: key)
    }

    func deleteAll() throws {
        storage.removeAll()
    }
}