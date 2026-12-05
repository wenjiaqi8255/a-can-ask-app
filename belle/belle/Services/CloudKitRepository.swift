import Foundation
import CloudKit

protocol CloudKitRepositoryProtocol {
    // MARK: - SymptomEntry Operations
    func fetchSymptomEntries(for userID: String) async throws -> [SymptomEntry]
    func saveSymptomEntry(_ entry: SymptomEntry) async throws -> SymptomEntry
    func deleteSymptomEntry(_ entry: SymptomEntry) async throws
    func fetchSymptomEntries(for userID: String, limit: Int, offset: Int) async throws -> [SymptomEntry]
    func fetchSymptomEntries(for userID: String, from startDate: Date, to endDate: Date) async throws -> [SymptomEntry]

    // MARK: - User Operations
    func saveUser(_ user: User) async throws -> User
    func fetchUser(_ userID: String) async throws -> User?
    func updateUser(_ user: User) async throws -> User

    // MARK: - PatternAnalysis Operations
    func fetchPatternAnalyses(for userID: String) async throws -> [PatternAnalysis]
    func savePatternAnalysis(_ analysis: PatternAnalysis) async throws -> PatternAnalysis
    func deletePatternAnalysis(_ analysis: PatternAnalysis) async throws

    // MARK: - Sync Operations
    func syncPendingChanges() async throws
    func checkAccountStatus() async throws -> Bool
}

class CloudKitRepository: CloudKitRepositoryProtocol {
    private let container: CKContainer
    private let privateDatabase: CKDatabase

    // Retry configuration
    private let maxRetryAttempts = 3
    private let baseRetryDelay: TimeInterval = 1.0

    init(containerIdentifier: String = "iCloud.com.wenjiaqi.belle") {
        self.container = CKContainer(identifier: containerIdentifier)
        self.privateDatabase = container.privateCloudDatabase
    }

    // MARK: - SymptomEntry Operations

    func fetchSymptomEntries(for userID: String) async throws -> [SymptomEntry] {
        return try await performWithRetry {
            let predicate = NSPredicate(format: "userID == %@", userID)
            let query = CKQuery(recordType: "SymptomEntry", predicate: predicate)
            query.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]

            let (matchResults, _) = try await self.privateDatabase.records(matching: query)
            var entries: [SymptomEntry] = []

            for (_, result) in matchResults {
                switch result {
                case .success(let record):
                    if let entry = self.symptomEntryFromCKRecord(record) {
                        entries.append(entry)
                    }
                case .failure(let error):
                    print("⚠️ Error fetching SymptomEntry record: \(error)")
                }
            }

            return entries.sorted { $0.timestamp > $1.timestamp }
        }
    }

    func saveSymptomEntry(_ entry: SymptomEntry) async throws -> SymptomEntry {
        return try await performWithRetry {
            let record = entry.toCKRecord()

            let savedRecord = try await self.privateDatabase.save(record)
            if let savedEntry = self.symptomEntryFromCKRecord(savedRecord) {
                return savedEntry
            } else {
                throw CloudKitError.saveError(URLError(.badServerResponse))
            }
        }
    }

    func deleteSymptomEntry(_ entry: SymptomEntry) async throws {
        try await performWithRetry {
            guard let recordID = entry.cloudKitRecordID else {
                throw CloudKitError.deleteError(URLError(.badURL))
            }
            try await self.privateDatabase.deleteRecord(withID: recordID)
        }
    }

    func fetchSymptomEntries(for userID: String, limit: Int, offset: Int) async throws -> [SymptomEntry] {
        return try await performWithRetry {
            let predicate = NSPredicate(format: "userID == %@", userID)
            let query = CKQuery(recordType: "SymptomEntry", predicate: predicate)
            query.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]

            let (matchResults, _) = try await self.privateDatabase.records(matching: query)
            var entries: [SymptomEntry] = []

            for (_, result) in matchResults {
                switch result {
                case .success(let record):
                    if let entry = self.symptomEntryFromCKRecord(record) {
                        entries.append(entry)
                    }
                case .failure(let error):
                    print("⚠️ Error fetching SymptomEntry record: \(error)")
                }
            }

            // Apply pagination
            let startIndex = offset
            let endIndex = min(startIndex + limit, entries.count)

            if startIndex < entries.count {
                return Array(entries[startIndex..<endIndex])
            } else {
                return []
            }
        }
    }

    func fetchSymptomEntries(for userID: String, from startDate: Date, to endDate: Date) async throws -> [SymptomEntry] {
        return try await performWithRetry {
            let predicate = NSPredicate(format: "userID == %@ AND timestamp >= %@ AND timestamp <= %@",
                                      userID, startDate as NSDate, endDate as NSDate)
            let query = CKQuery(recordType: "SymptomEntry", predicate: predicate)
            query.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]

            let (matchResults, _) = try await self.privateDatabase.records(matching: query)
            var entries: [SymptomEntry] = []

            for (_, result) in matchResults {
                switch result {
                case .success(let record):
                    if let entry = self.symptomEntryFromCKRecord(record) {
                        entries.append(entry)
                    }
                case .failure(let error):
                    print("⚠️ Error fetching SymptomEntry record: \(error)")
                }
            }

            return entries.sorted { $0.timestamp > $1.timestamp }
        }
    }

    // MARK: - User Operations

    func saveUser(_ user: User) async throws -> User {
        return try await performWithRetry {
            let record = user.toCKRecord()

            let savedRecord = try await self.privateDatabase.save(record)
            if let savedUser = self.userFromCKRecord(savedRecord) {
                return savedUser
            } else {
                throw CloudKitError.saveError(URLError(.badServerResponse))
            }
        }
    }

    func fetchUser(_ userID: String) async throws -> User? {
        return try await performWithRetry {
            let predicate = NSPredicate(format: "id == %@", userID)
            let query = CKQuery(recordType: "User", predicate: predicate)

            let (matchResults, _) = try await self.privateDatabase.records(matching: query)

            for (_, result) in matchResults {
                switch result {
                case .success(let record):
                    return self.userFromCKRecord(record)
                case .failure(let error):
                    print("⚠️ Error fetching User record: \(error)")
                }
            }

            return nil
        }
    }

    func updateUser(_ user: User) async throws -> User {
        return try await saveUser(user)
    }

    // MARK: - PatternAnalysis Operations

    func fetchPatternAnalyses(for userID: String) async throws -> [PatternAnalysis] {
        return try await performWithRetry {
            let predicate = NSPredicate(format: "userID == %@", userID)
            let query = CKQuery(recordType: "PatternAnalysis", predicate: predicate)
            query.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]

            let (matchResults, _) = try await self.privateDatabase.records(matching: query)
            var analyses: [PatternAnalysis] = []

            for (_, result) in matchResults {
                switch result {
                case .success(let record):
                    if let analysis = self.patternAnalysisFromCKRecord(record) {
                        analyses.append(analysis)
                    }
                case .failure(let error):
                    print("⚠️ Error fetching PatternAnalysis record: \(error)")
                }
            }

            return analyses.sorted { $0.createdAt > $1.createdAt }
        }
    }

    func savePatternAnalysis(_ analysis: PatternAnalysis) async throws -> PatternAnalysis {
        return try await performWithRetry {
            let record = analysis.toCKRecord()

            let savedRecord = try await self.privateDatabase.save(record)
            if let savedAnalysis = self.patternAnalysisFromCKRecord(savedRecord) {
                return savedAnalysis
            } else {
                throw CloudKitError.saveError(URLError(.badServerResponse))
            }
        }
    }

    func deletePatternAnalysis(_ analysis: PatternAnalysis) async throws {
        try await performWithRetry {
            guard let recordID = analysis.cloudKitRecordID else {
                throw CloudKitError.deleteError(URLError(.badURL))
            }
            try await self.privateDatabase.deleteRecord(withID: recordID)
        }
    }

    // MARK: - Sync Operations

    func syncPendingChanges() async throws {
        // For now, just check account status
        // In a future version, this would sync offline queue
        let isAccountAvailable = try await checkAccountStatus()
        if !isAccountAvailable {
            throw CloudKitError.accountNotAvailable
        }
    }

    func checkAccountStatus() async throws -> Bool {
        do {
            let status = try await container.accountStatus()
            return status == .available
        } catch {
            throw CloudKitError.accountNotAvailable
        }
    }

    // MARK: - Private Helper Methods

    private func performWithRetry<T>(_ operation: @escaping () async throws -> T) async throws -> T {
        var lastError: Error?

        for attempt in 1...maxRetryAttempts {
            do {
                return try await operation()
            } catch {
                lastError = error

                // Don't retry on certain errors
                if let ckError = error as? CKError {
                    switch ckError.code {
                    case .userDeletedZone, .managedAccountRestricted, .accountTemporarilyUnavailable:
                        throw error
                    default:
                        break
                    }
                }

                // If this is not the last attempt, wait before retrying
                if attempt < maxRetryAttempts {
                    let delay = baseRetryDelay * pow(2.0, Double(attempt - 1))
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    print("🔄 CloudKit operation failed, retrying in \(delay)s (attempt \(attempt)/\(maxRetryAttempts))")
                }
            }
        }

        throw lastError ?? CloudKitError.unknownError
    }

    // MARK: - CloudKit Record Conversion

    private func symptomEntryFromCKRecord(_ record: CKRecord) -> SymptomEntry? {
        let idString = record.recordID.recordName
        guard let id = UUID(uuidString: idString),
              let bodyPart = record["bodyPart"] as? String,
              let painLevel = record["painLevel"] as? Int,
              let timestamp = record["timestamp"] as? Date,
              let llmAnalysis = record["llmAnalysis"] as? String,
              let userID = record["userID"] as? String else {
            print("❌ Failed to parse SymptomEntry from CKRecord")
            return nil
        }

        return SymptomEntry(
            id: id,
            bodyPart: bodyPart,
            painLevel: painLevel,
            timestamp: timestamp,
            llmAnalysis: llmAnalysis,
            userID: userID,
            cloudKitRecordID: record.recordID
        )
    }

    private func userFromCKRecord(_ record: CKRecord) -> User? {
        guard let id = record["id"] as? String,
              let createdAt = record["createdAt"] as? Date,
              let preferredLanguage = record["preferredLanguage"] as? String,
              let notificationsEnabled = record["notificationsEnabled"] as? Bool else {
            print("❌ Failed to parse User from CKRecord")
            return nil
        }

        return User(
            id: id,
            createdAt: createdAt,
            preferredLanguage: preferredLanguage,
            notificationsEnabled: notificationsEnabled,
            cloudKitRecordID: record.recordID
        )
    }

    private func patternAnalysisFromCKRecord(_ record: CKRecord) -> PatternAnalysis? {
        let idString = record.recordID.recordName
        guard let id = UUID(uuidString: idString),
              let userID = record["userID"] as? String,
              let pattern = record["pattern"] as? String,
              let confidence = record["confidence"] as? Double,
              let timeframe = record["timeframe"] as? String,
              let relatedBodyParts = record["relatedBodyParts"] as? [String],
              let createdAt = record["createdAt"] as? Date else {
            print("❌ Failed to parse PatternAnalysis from CKRecord")
            return nil
        }

        return PatternAnalysis(
            id: id,
            userID: userID,
            pattern: pattern,
            confidence: confidence,
            timeframe: timeframe,
            relatedBodyParts: relatedBodyParts,
            createdAt: createdAt,
            cloudKitRecordID: record.recordID
        )
    }
}

// MARK: - Enhanced CloudKit Error Types

enum CloudKitError: LocalizedError {
    case fetchError(Error)
    case saveError(Error)
    case deleteError(Error)
    case accountNotAvailable
    case accountRestricted
    case unknownError
    case networkUnavailable
    case quotaExceeded
    case containerNotConfigured
    case networkFailure
    case rateLimited

    var errorDescription: String? {
        switch self {
        case .fetchError(let error):
            return "Failed to fetch data: \(error.localizedDescription)"
        case .saveError(let error):
            return "Failed to save data: \(error.localizedDescription)"
        case .deleteError(let error):
            return "Failed to delete data: \(error.localizedDescription)"
        case .accountNotAvailable:
            return "iCloud account is not available. Please check your iCloud settings."
        case .accountRestricted:
            return "iCloud account is restricted. Please check your device settings."
        case .unknownError:
            return "An unknown CloudKit error occurred."
        case .networkUnavailable:
            return "Network connection is unavailable. Please check your internet connection and try again."
        case .quotaExceeded:
            return "iCloud storage quota exceeded. Please free up space in your iCloud storage."
        case .containerNotConfigured:
            return "CloudKit container is not configured. Please see docs/SETUP_GUIDE.md for setup instructions."
        case .networkFailure:
            return "Network failure occurred. Please check your internet connection."
        case .rateLimited:
            return "CloudKit request rate limited. Please try again later."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .accountNotAvailable:
            return "Go to Settings > [Your Name] > iCloud and make sure you're signed in."
        case .accountRestricted:
            return "Check your device restrictions and ensure iCloud access is allowed."
        case .networkUnavailable:
            return "Please check your internet connection and try again."
        case .quotaExceeded:
            return "Manage your iCloud storage in Settings > [Your Name] > iCloud."
        default:
            return "Please try again later or contact support if the problem persists."
        }
    }
}