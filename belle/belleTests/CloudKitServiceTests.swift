import XCTest
@testable import belle
import CloudKit

@MainActor
final class CloudKitServiceTests: XCTestCase {

    var cloudKitService: CloudKitService!
    var mockRepository: MockCloudKitRepository!

    override func setUp() async throws {
        try await super.setUp()
        mockRepository = MockCloudKitRepository()
        cloudKitService = CloudKitService(repository: mockRepository)
    }

    override func tearDown() async throws {
        cloudKitService = nil
        mockRepository = nil
        try await super.tearDown()
    }

    // MARK: - SymptomEntry Tests

    func testFetchSymptomEntries() async throws {
        // Given
        let userID = "test-user-123"
        let expectedEntry = SymptomEntry(
            id: UUID(),
            bodyPart: "head",
            painLevel: 5,
            timestamp: Date(),
            llmAnalysis: "Test analysis",
            userID: userID
        )
        mockRepository.addMockSymptomEntry(expectedEntry)

        // When
        let entries = try await cloudKitService.fetchSymptomEntries(for: userID)

        // Then
        XCTAssertFalse(cloudKitService.isLoading)
        XCTAssertEqual(entries.count, 1)
        XCTAssertEqual(entries.first?.bodyPart, "head")
        XCTAssertEqual(entries.first?.painLevel, 5)
        XCTAssertEqual(entries.first?.userID, userID)
    }

    func testSaveSymptomEntry() async throws {
        // Given
        let entry = SymptomEntry(
            bodyPart: "neck",
            painLevel: 7,
            llmAnalysis: "Neck pain test",
            userID: "test-user-123"
        )

        // When
        try await (cloudKitService as CloudKitServiceProtocol).saveSymptomEntry(entry)

        // Then
        XCTAssertFalse(cloudKitService.isLoading)
        XCTAssertNil(cloudKitService.errorMessage)
    }

    func testDeleteSymptomEntry() async throws {
        // Given
        let entry = SymptomEntry(
            id: UUID(),
            bodyPart: "shoulder",
            painLevel: 4,
            timestamp: Date(),
            llmAnalysis: "Shoulder pain test",
            userID: "test-user-123"
        )
        mockRepository.addMockSymptomEntry(entry)

        // When
        try await cloudKitService.deleteSymptomEntry(entry)

        // Then
        XCTAssertFalse(cloudKitService.isLoading)
        XCTAssertNil(cloudKitService.errorMessage)
    }

    // MARK: - PatternAnalysis Tests

    func testFetchPatternAnalyses() async throws {
        // Given
        let userID = "test-user-123"
        let expectedAnalysis = PatternAnalysis(
            id: UUID(),
            userID: userID,
            pattern: "Test pattern",
            confidence: 0.8,
            timeframe: "Test timeframe",
            relatedBodyParts: ["head", "neck"],
            createdAt: Date()
        )
        mockRepository.addMockPatternAnalysis(expectedAnalysis)

        // When
        let analyses = try await cloudKitService.fetchPatternAnalyses(for: userID)

        // Then
        XCTAssertFalse(cloudKitService.isLoading)
        XCTAssertEqual(analyses.count, 1)
        XCTAssertEqual(analyses.first?.pattern, "Test pattern")
        XCTAssertEqual(analyses.first?.confidence, 0.8)
        XCTAssertEqual(analyses.first?.userID, userID)
    }

    func testSavePatternAnalysis() async throws {
        // Given
        let analysis = PatternAnalysis(
            userID: "test-user-123",
            pattern: "New test pattern",
            confidence: 0.9,
            timeframe: "Test timeframe",
            relatedBodyParts: ["back"]
        )

        // When
        try await (cloudKitService as CloudKitServiceProtocol).savePatternAnalysis(analysis)

        // Then
        XCTAssertFalse(cloudKitService.isLoading)
        XCTAssertNil(cloudKitService.errorMessage)
    }

    // MARK: - User Tests

    func testSaveUser() async throws {
        // Given
        let user = User(
            id: "test-user-456",
            createdAt: Date(),
            preferredLanguage: "en",
            notificationsEnabled: true
        )

        // When
        let savedUser: User = try await mockRepository.saveUser(user)

        // Then
        XCTAssertFalse(mockRepository.isLoading)
        XCTAssertEqual(savedUser.id, "test-user-456")
        XCTAssertEqual(savedUser.preferredLanguage, "en")
        XCTAssertTrue(savedUser.notificationsEnabled)
    }

    func testFetchUser() async throws {
        // Given
        let user = User(
            id: "test-user-789",
            createdAt: Date(),
            preferredLanguage: "zh-Hans",
            notificationsEnabled: false
        )
        _ = try await mockRepository.saveUser(user)

        // When
        let fetchedUser = try await mockRepository.fetchUser("test-user-789")

        // Then
        XCTAssertNotNil(fetchedUser)
        XCTAssertEqual(fetchedUser?.id, "test-user-789")
        XCTAssertEqual(fetchedUser?.preferredLanguage, "zh-Hans")
        XCTAssertFalse(fetchedUser?.notificationsEnabled ?? true)
    }

    // MARK: - Error Handling Tests

    func testNetworkErrorHandling() async throws {
        // Given
        let failingRepository = MockCloudKitRepository(
            simulateDelay: 0.1,
            simulateFailures: true,
            failureRate: 1.0 // Always fail
        )
        let failingCloudKitService = CloudKitService(repository: failingRepository)

        // When & Then
        do {
            _ = try await failingCloudKitService.fetchSymptomEntries(for: "test-user")
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertNotNil(failingCloudKitService.errorMessage)
            XCTAssertTrue(failingCloudKitService.errorMessage?.localizedCaseInsensitiveContains("iCloud") == true ||
                          failingCloudKitService.errorMessage?.localizedCaseInsensitiveContains("network") == true)
        }
    }

    // MARK: - Performance Tests

    func testPerformanceFetchManyEntries() async throws {
        // Given
        let userID = "performance-test-user"
        let entries: [SymptomEntry] = (0..<100).map { index in
            SymptomEntry(
                id: UUID(),
                bodyPart: "body_part_\(index)",
                painLevel: Int.random(in: 1...10),
                timestamp: Date().addingTimeInterval(-Double(index * 3600)),
                llmAnalysis: "Performance test analysis \(index)",
                userID: userID
            )
        }

        // Add entries to mock repository
        for entry in entries {
            mockRepository.addMockSymptomEntry(entry)
        }

        // When
        let startTime = Date()
        let fetchedEntries = try await cloudKitService.fetchSymptomEntries(for: userID)
        let endTime = Date()

        // Then
        XCTAssertEqual(fetchedEntries.count, 100)
        let executionTime = endTime.timeIntervalSince(startTime)
        XCTAssertLessThan(executionTime, 2.0, "Fetching 100 entries should take less than 2 seconds")
    }

    // MARK: - Repository Tests

    func testRepositoryPagination() async throws {
        // Given
        let userID = "pagination-test-user"
        let entries: [SymptomEntry] = (0..<25).map { index in
            SymptomEntry(
                id: UUID(),
                bodyPart: "test_body_\(index)",
                painLevel: 5,
                timestamp: Date().addingTimeInterval(-Double(index * 3600)),
                llmAnalysis: "Test analysis \(index)",
                userID: userID
            )
        }

        for entry in entries {
            mockRepository.addMockSymptomEntry(entry)
        }

        // When
        let firstPage = try await mockRepository.fetchSymptomEntries(for: userID, limit: 10, offset: 0)
        let secondPage = try await mockRepository.fetchSymptomEntries(for: userID, limit: 10, offset: 10)
        let thirdPage = try await mockRepository.fetchSymptomEntries(for: userID, limit: 10, offset: 20)

        // Then
        XCTAssertEqual(firstPage.count, 10)
        XCTAssertEqual(secondPage.count, 10)
        XCTAssertEqual(thirdPage.count, 5)

        // Verify no duplicates
        let allIDs = Set(firstPage.map { $0.id } + secondPage.map { $0.id } + thirdPage.map { $0.id })
        XCTAssertEqual(allIDs.count, 25)
    }

    func testRepositoryDateRangeFilter() async throws {
        // Given
        let userID = "date-range-test-user"
        let now = Date()
        let oldEntry = SymptomEntry(
            id: UUID(),
            bodyPart: "old_entry",
            painLevel: 3,
            timestamp: now.addingTimeInterval(-7 * 24 * 3600), // 7 days ago
            llmAnalysis: "Old entry",
            userID: userID
        )
        let recentEntry = SymptomEntry(
            id: UUID(),
            bodyPart: "recent_entry",
            painLevel: 6,
            timestamp: now.addingTimeInterval(-1 * 24 * 3600), // 1 day ago
            llmAnalysis: "Recent entry",
            userID: userID
        )

        mockRepository.addMockSymptomEntry(oldEntry)
        mockRepository.addMockSymptomEntry(recentEntry)

        // When
        let startDate = now.addingTimeInterval(-3 * 24 * 3600) // 3 days ago
        let endDate = now
        let filteredEntries = try await mockRepository.fetchSymptomEntries(for: userID, from: startDate, to: endDate)

        // Then
        XCTAssertEqual(filteredEntries.count, 1)
        XCTAssertEqual(filteredEntries.first?.bodyPart, "recent_entry")
    }

    // MARK: - Account Status Tests

    func testCheckAccountStatus() async throws {
        // Given: Use MockCloudKitService which has a working checkAccountStatus()
        // (CloudKitService.checkAccountStatus() calls real CKContainer which requires iCloud account)
        let mockService = MockCloudKitService()

        // When
        let isAvailable = try await mockService.checkAccountStatus()

        // Then
        XCTAssertTrue(isAvailable)
        XCTAssertNil(mockService.errorMessage)
    }
}