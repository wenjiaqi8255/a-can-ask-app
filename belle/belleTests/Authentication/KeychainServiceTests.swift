import XCTest
@testable import belle

final class KeychainServiceTests: XCTestCase {

    var keychainService: KeychainService!

    override func setUpWithError() throws {
        keychainService = KeychainService()
    }

    override func tearDownWithError() throws {
        // Clean up all test data
        try? keychainService.deleteAll()
    }

    func testStoreAndRetrieveString() throws {
        let testString = "Test String Value"
        let key = "test_string_key"

        // Store the string
        XCTAssertNoThrow(try keychainService.store(testString, forKey: key))

        // Retrieve the string
        let retrievedString: String? = try keychainService.retrieve(String.self, forKey: key)
        XCTAssertNotNil(retrievedString)
        XCTAssertEqual(retrievedString, testString)
    }

    func testStoreAndRetrieveCodableObject() throws {
        let testUser = User(
            id: "test-user-123",
            email: "test@example.com",
            name: "Test User"
        )
        let key = "test_user_key"

        // Store the user object
        XCTAssertNoThrow(try keychainService.store(testUser, forKey: key))

        // Retrieve the user object
        let retrievedUser: User? = try keychainService.retrieve(User.self, forKey: key)
        XCTAssertNotNil(retrievedUser)
        XCTAssertEqual(retrievedUser?.id, testUser.id)
        XCTAssertEqual(retrievedUser?.email, testUser.email)
        XCTAssertEqual(retrievedUser?.name, testUser.name)
    }

    func testRetrieveNonExistentKey() throws {
        let nonExistentKey = "non_existent_key"

        // Try to retrieve a non-existent key
        let retrievedString: String? = try keychainService.retrieve(String.self, forKey: nonExistentKey)
        XCTAssertNil(retrievedString)
    }

    func testDeleteExistingKey() throws {
        let testString = "Test String to Delete"
        let key = "test_delete_key"

        // Store and verify
        try keychainService.store(testString, forKey: key)
        var retrievedString: String? = try keychainService.retrieve(String.self, forKey: key)
        XCTAssertNotNil(retrievedString)

        // Delete
        XCTAssertNoThrow(try keychainService.delete(forKey: key))

        // Verify deletion
        retrievedString = try keychainService.retrieve(String.self, forKey: key)
        XCTAssertNil(retrievedString)
    }

    func testDeleteNonExistentKey() throws {
        let nonExistentKey = "non_existent_delete_key"

        // Deleting non-existent key should not throw
        XCTAssertNoThrow(try keychainService.delete(forKey: nonExistentKey))
    }

    func testOverwriteExistingKey() throws {
        let initialString = "Initial Value"
        let updatedString = "Updated Value"
        let key = "test_overwrite_key"

        // Store initial value
        try keychainService.store(initialString, forKey: key)

        // Overwrite with new value
        try keychainService.store(updatedString, forKey: key)

        // Retrieve and verify updated value
        let retrievedString: String? = try keychainService.retrieve(String.self, forKey: key)
        XCTAssertNotNil(retrievedString)
        XCTAssertEqual(retrievedString, updatedString)
    }

    func testDeleteAll() throws {
        let stringKey = "test_string"
        let userKey = "test_user"
        let testString = "Test String"
        let testUser = User(id: "user123", email: "test@test.com", name: "Test")

        // Store multiple items
        try keychainService.store(testString, forKey: stringKey)
        try keychainService.store(testUser, forKey: userKey)

        // Verify they exist
        XCTAssertNotNil(try keychainService.retrieve(String.self, forKey: stringKey))
        XCTAssertNotNil(try keychainService.retrieve(User.self, forKey: userKey))

        // Delete all
        XCTAssertNoThrow(try keychainService.deleteAll())

        // Verify they're all deleted
        XCTAssertNil(try keychainService.retrieve(String.self, forKey: stringKey))
        XCTAssertNil(try keychainService.retrieve(User.self, forKey: userKey))
    }
}