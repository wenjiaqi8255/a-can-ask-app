import Foundation
import CloudKit
import Combine

class MockCloudKitService: CloudKitServiceProtocol, ObservableObject {
    // MARK: - CloudKitRepositoryProtocol implementation

    private let mockRepository = MockCloudKitRepository()

    func fetchSymptomEntries(for userID: String) async throws -> [SymptomEntry] {
        return try await mockRepository.fetchSymptomEntries(for: userID)
    }

    func saveSymptomEntry(_ entry: SymptomEntry) async throws {
        // Discard the returned entry to match CloudKitServiceProtocol
        let _ = try await mockRepository.saveSymptomEntry(entry)
    }

    func deleteSymptomEntry(_ entry: SymptomEntry) async throws {
        try await mockRepository.deleteSymptomEntry(entry)
    }

    func fetchPatternAnalyses(for userID: String) async throws -> [PatternAnalysis] {
        return try await mockRepository.fetchPatternAnalyses(for: userID)
    }

    func savePatternAnalysis(_ analysis: PatternAnalysis) async throws {
        // Discard the returned analysis to match CloudKitServiceProtocol
        let _ = try await mockRepository.savePatternAnalysis(analysis)
    }

    // MARK: - Account Status (extension method mock)

    @Published var errorMessage: String?

    /// Simulates CloudKitService's checkAccountStatus extension method for test environments
    func checkAccountStatus() async throws -> Bool {
        try await mockRepository.checkAccountStatus()
    }
}

class MockCloudKitRepository: CloudKitRepositoryProtocol {
    @Published var isLoading = false
    @Published var errorMessage: String?

    // Mock data storage
    private var mockSymptomEntries: [SymptomEntry] = []
    private var mockPatternAnalyses: [PatternAnalysis] = []
    private var mockUsers: [User] = []

    // Configuration
    private let simulateDelay: TimeInterval
    private let simulateFailures: Bool
    private let failureRate: Double

    init(simulateDelay: TimeInterval = 0.5, simulateFailures: Bool = false, failureRate: Double = 0.1) {
        self.simulateDelay = simulateDelay
        self.simulateFailures = simulateFailures
        self.failureRate = failureRate
        setupMockData()
    }

    // MARK: - SymptomEntry Operations

    func fetchSymptomEntries(for userID: String) async throws -> [SymptomEntry] {
        isLoading = true
        defer { isLoading = false }

        try await simulateNetworkOperation()

        let entries = mockSymptomEntries
            .filter { $0.userID == userID }
            .sorted { $0.timestamp > $1.timestamp }

        print("📊 Mock: Fetched \(entries.count) symptom entries for user \(userID)")
        return entries
    }

    func saveSymptomEntry(_ entry: SymptomEntry) async throws -> SymptomEntry {
        isLoading = true
        defer { isLoading = false }

        try await simulateNetworkOperation()

        var savedEntry = entry
        // Check if entry already exists
        if let index = mockSymptomEntries.firstIndex(where: { $0.id == entry.id }) {
            mockSymptomEntries[index] = entry
            savedEntry = entry
            print("💾 Mock: Updated existing symptom entry")
        } else {
            mockSymptomEntries.append(entry)
            savedEntry = entry
            print("💾 Mock: Saved new symptom entry")
        }

        return savedEntry
    }

    func deleteSymptomEntry(_ entry: SymptomEntry) async throws {
        isLoading = true
        defer { isLoading = false }

        try await simulateNetworkOperation()

        if let index = mockSymptomEntries.firstIndex(where: { $0.id == entry.id }) {
            mockSymptomEntries.remove(at: index)
            print("🗑️ Mock: Deleted symptom entry")
        } else {
            print("⚠️ Mock: Symptom entry not found for deletion")
        }
    }

    func fetchSymptomEntries(for userID: String, limit: Int, offset: Int) async throws -> [SymptomEntry] {
        let entries = try await fetchSymptomEntries(for: userID)
        let startIndex = offset
        let endIndex = min(startIndex + limit, entries.count)
        return startIndex < entries.count ? Array(entries[startIndex..<endIndex]) : []
    }

    func fetchSymptomEntries(for userID: String, from startDate: Date, to endDate: Date) async throws -> [SymptomEntry] {
        let entries = try await fetchSymptomEntries(for: userID)
        return entries.filter { entry in
            entry.timestamp >= startDate && entry.timestamp <= endDate
        }
    }

    // MARK: - PatternAnalysis Operations

    func fetchPatternAnalyses(for userID: String) async throws -> [PatternAnalysis] {
        isLoading = true
        defer { isLoading = false }

        try await simulateNetworkOperation()

        let analyses = mockPatternAnalyses
            .filter { $0.userID == userID }
            .sorted { $0.createdAt > $1.createdAt }

        print("📊 Mock: Fetched \(analyses.count) pattern analyses for user \(userID)")
        return analyses
    }

    func savePatternAnalysis(_ analysis: PatternAnalysis) async throws -> PatternAnalysis {
        isLoading = true
        defer { isLoading = false }

        try await simulateNetworkOperation()

        var savedAnalysis = analysis
        // Check if analysis already exists
        if let index = mockPatternAnalyses.firstIndex(where: { $0.id == analysis.id }) {
            mockPatternAnalyses[index] = analysis
            savedAnalysis = analysis
            print("💾 Mock: Updated existing pattern analysis")
        } else {
            mockPatternAnalyses.append(analysis)
            savedAnalysis = analysis
            print("💾 Mock: Saved new pattern analysis")
        }

        return savedAnalysis
    }

    func deletePatternAnalysis(_ analysis: PatternAnalysis) async throws {
        isLoading = true
        defer { isLoading = false }

        try await simulateNetworkOperation()

        if let index = mockPatternAnalyses.firstIndex(where: { $0.id == analysis.id }) {
            mockPatternAnalyses.remove(at: index)
            print("🗑️ Mock: Deleted pattern analysis")
        } else {
            print("⚠️ Mock: Pattern analysis not found for deletion")
        }
    }

    // MARK: - User Operations

    func saveUser(_ user: User) async throws -> User {
        isLoading = true
        defer { isLoading = false }

        try await simulateNetworkOperation()

        // Check if user already exists
        if let index = mockUsers.firstIndex(where: { $0.id == user.id }) {
            mockUsers[index] = user
            print("💾 Mock: Updated existing user")
        } else {
            mockUsers.append(user)
            print("💾 Mock: Saved new user")
        }

        return user
    }

    func fetchUser(_ userID: String) async throws -> User? {
        isLoading = true
        defer { isLoading = false }

        try await simulateNetworkOperation()

        if mockUsers.first(where: { $0.id == userID }) != nil {
            print("📊 Mock: Fetched user \(userID)")
        } else {
            print("⚠️ Mock: User \(userID) not found")
        }

        return mockUsers.first { $0.id == userID }
    }

    func updateUser(_ user: User) async throws -> User {
        return try await saveUser(user)
    }

    // MARK: - Sync Operations

    func syncPendingChanges() async throws {
        isLoading = true
        defer { isLoading = false }

        try await simulateNetworkOperation()
        print("🔄 Mock: Synced pending changes")
    }

    func checkAccountStatus() async throws -> Bool {
        try await simulateNetworkOperation()
        return true // Mock always returns available
    }

    // MARK: - Mock Data Setup

    private func setupMockData() {
        let mockUserID = "mock-user-123"

        // Mock symptom entries
        mockSymptomEntries = [
            SymptomEntry(
                id: UUID(),
                bodyPart: "head",
                painLevel: 6,
                timestamp: Date().addingTimeInterval(-3600), // 1 hour ago
                llmAnalysis: "Moderate headache可能与压力或睡眠不足有关。建议保持充足休息，适当饮水。",
                userID: mockUserID
            ),
            SymptomEntry(
                id: UUID(),
                bodyPart: "left_shoulder",
                painLevel: 4,
                timestamp: Date().addingTimeInterval(-86400), // 1 day ago
                llmAnalysis: "轻度肩部疼痛可能由于长时间保持同一姿势引起。建议定期休息和伸展运动。",
                userID: mockUserID
            ),
            SymptomEntry(
                id: UUID(),
                bodyPart: "right_knee",
                painLevel: 7,
                timestamp: Date().addingTimeInterval(-172800), // 2 days ago
                llmAnalysis: "中度膝痛可能与过度使用或轻微损伤有关。建议减少负重活动，适当冷敷。",
                userID: mockUserID
            )
        ]

        // Mock pattern analyses
        mockPatternAnalyses = [
            PatternAnalysis(
                id: UUID(),
                userID: mockUserID,
                pattern: "头部疼痛在工作日的下午更为常见，可能与工作压力和长时间屏幕使用有关",
                confidence: 0.85,
                timeframe: "过去30天",
                relatedBodyParts: ["head", "neck", "shoulders"],
                createdAt: Date().addingTimeInterval(-3600)
            ),
            PatternAnalysis(
                id: UUID(),
                userID: mockUserID,
                pattern: "左肩疼痛在运动后24小时内加重，可能与运动强度或姿势不当有关",
                confidence: 0.72,
                timeframe: "过去2周",
                relatedBodyParts: ["left_shoulder", "left_arm", "upper_back"],
                createdAt: Date().addingTimeInterval(-86400)
            )
        ]

        // Mock user
        mockUsers = [
            User(
                id: mockUserID,
                createdAt: Date().addingTimeInterval(-2592000), // 30 days ago
                preferredLanguage: "zh-Hans",
                notificationsEnabled: true
            )
        ]

        print("🔧 Mock CloudKit service initialized with \(mockSymptomEntries.count) entries, \(mockPatternAnalyses.count) analyses, and \(mockUsers.count) users")
    }

    // MARK: - Mock Network Simulation

    private func simulateNetworkOperation() async throws {
        // Simulate network delay
        if simulateDelay > 0 {
            try await Task.sleep(nanoseconds: UInt64(simulateDelay * 1_000_000_000))
        }

        // Simulate failures — use >= to guarantee failure when failureRate == 1.0
        // (avoids floating-point edge case where Double.random(in: 0...1) can return exactly 1.0)
        if simulateFailures && failureRate > Double.random(in: 0...1) {
            throw CloudKitError.networkUnavailable
        }
    }

    // MARK: - Test Helpers

    func addMockSymptomEntry(_ entry: SymptomEntry) {
        mockSymptomEntries.append(entry)
        print("🔧 Test: Added mock symptom entry")
    }

    func addMockPatternAnalysis(_ analysis: PatternAnalysis) {
        mockPatternAnalyses.append(analysis)
        print("🔧 Test: Added mock pattern analysis")
    }

    func clearAllMockData() {
        mockSymptomEntries.removeAll()
        mockPatternAnalyses.removeAll()
        mockUsers.removeAll()
        print("🔧 Test: Cleared all mock data")
    }

    func getMockDataCounts() -> (symptoms: Int, analyses: Int, users: Int) {
        return (mockSymptomEntries.count, mockPatternAnalyses.count, mockUsers.count)
    }
}
