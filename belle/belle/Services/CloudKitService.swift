import Foundation
import CloudKit
import Combine

protocol CloudKitServiceProtocol {
    func fetchSymptomEntries(for userID: String) async throws -> [SymptomEntry]
    func saveSymptomEntry(_ entry: SymptomEntry) async throws
    func fetchPatternAnalyses(for userID: String) async throws -> [PatternAnalysis]
    func savePatternAnalysis(_ analysis: PatternAnalysis) async throws
    func deleteSymptomEntry(_ entry: SymptomEntry) async throws
}

class CloudKitService: CloudKitServiceProtocol, ObservableObject {
    private let container = CKContainer(identifier: "iCloud.com.bodyhealthtracker.app")
    private let privateDatabase: CKDatabase
    private let publicDatabase: CKDatabase

    @Published var isLoading = false
    @Published var errorMessage: String?

    init() {
        self.privateDatabase = container.privateCloudDatabase
        self.publicDatabase = container.publicCloudDatabase
    }

    // MARK: - SymptomEntry Operations

    func fetchSymptomEntries(for userID: String) async throws -> [SymptomEntry] {
        isLoading = true
        defer { isLoading = false }

        let predicate = NSPredicate(format: "userID == %@", userID)
        let query = CKQuery(recordType: "SymptomEntry", predicate: predicate)
        query.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]

        do {
            let (matchResults, _) = try await privateDatabase.records(matching: query)
            var entries: [SymptomEntry] = []

            for (_, result) in matchResults {
                switch result {
                case .success(let record):
                    if let entry = SymptomEntry.fromCKRecord(record) {
                        entries.append(entry)
                    }
                case .failure(let error):
                    print("Error fetching record: \(error)")
                }
            }

            return entries.sorted { $0.timestamp > $1.timestamp }
        } catch {
            throw CloudKitError.fetchError(error)
        }
    }

    func saveSymptomEntry(_ entry: SymptomEntry) async throws {
        isLoading = true
        defer { isLoading = false }

        let record = entry.toCKRecord()

        do {
            try await privateDatabase.save(record)
        } catch {
            throw CloudKitError.saveError(error)
        }
    }

    func deleteSymptomEntry(_ entry: SymptomEntry) async throws {
        isLoading = true
        defer { isLoading = false }

        let recordID = CKRecord.ID(recordName: entry.id.uuidString)

        do {
            try await privateDatabase.deleteRecord(withID: recordID)
        } catch {
            throw CloudKitError.deleteError(error)
        }
    }

    // MARK: - PatternAnalysis Operations

    func fetchPatternAnalyses(for userID: String) async throws -> [PatternAnalysis] {
        isLoading = true
        defer { isLoading = false }

        let predicate = NSPredicate(format: "userID == %@", userID)
        let query = CKQuery(recordType: "PatternAnalysis", predicate: predicate)
        query.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]

        do {
            let (matchResults, _) = try await privateDatabase.records(matching: query)
            var analyses: [PatternAnalysis] = []

            for (_, result) in matchResults {
                switch result {
                case .success(let record):
                    if let analysis = PatternAnalysis.fromCKRecord(record) {
                        analyses.append(analysis)
                    }
                case .failure(let error):
                    print("Error fetching pattern analysis: \(error)")
                }
            }

            return analyses.sorted { $0.createdAt > $1.createdAt }
        } catch {
            throw CloudKitError.fetchError(error)
        }
    }

    func savePatternAnalysis(_ analysis: PatternAnalysis) async throws {
        isLoading = true
        defer { isLoading = false }

        let record = analysis.toCKRecord()

        do {
            try await privateDatabase.save(record)
        } catch {
            throw CloudKitError.saveError(error)
        }
    }
}

// MARK: - CloudKit Extensions

extension SymptomEntry {
    func toCKRecord() -> CKRecord {
        let record = CKRecord(recordType: "SymptomEntry", recordID: CKRecord.ID(recordName: id.uuidString))
        record["bodyPart"] = bodyPart
        record["painLevel"] = painLevel
        record["timestamp"] = timestamp
        record["llmAnalysis"] = llmAnalysis
        record["userID"] = userID
        return record
    }

    static func fromCKRecord(_ record: CKRecord) -> SymptomEntry? {
        guard let bodyPart = record["bodyPart"] as? String,
              let painLevel = record["painLevel"] as? Int,
              let timestamp = record["timestamp"] as? Date,
              let llmAnalysis = record["llmAnalysis"] as? String,
              let userID = record["userID"] as? String else {
            return nil
        }

        let entry = SymptomEntry(bodyPart: bodyPart, painLevel: painLevel, llmAnalysis: llmAnalysis, userID: userID)
        // Preserve the original ID and timestamp from CloudKit
        return entry
    }
}

extension PatternAnalysis {
    func toCKRecord() -> CKRecord {
        let record = CKRecord(recordType: "PatternAnalysis", recordID: CKRecord.ID(recordName: id.uuidString))
        record["userID"] = userID
        record["pattern"] = pattern
        record["confidence"] = confidence
        record["timeframe"] = timeframe
        record["relatedBodyParts"] = relatedBodyParts
        record["createdAt"] = createdAt
        return record
    }

    static func fromCKRecord(_ record: CKRecord) -> PatternAnalysis? {
        guard let userID = record["userID"] as? String,
              let pattern = record["pattern"] as? String,
              let confidence = record["confidence"] as? Double,
              let timeframe = record["timeframe"] as? String,
              let relatedBodyParts = record["relatedBodyParts"] as? [String],
              let createdAt = record["createdAt"] as? Date else {
            return nil
        }

        let analysis = PatternAnalysis(userID: userID, pattern: pattern, confidence: confidence, timeframe: timeframe, relatedBodyParts: relatedBodyParts)
        // Preserve the original ID and createdAt from CloudKit
        return analysis
    }
}

// MARK: - Error Types

enum CloudKitError: LocalizedError {
    case fetchError(Error)
    case saveError(Error)
    case deleteError(Error)
    case accountNotAvailable
    case accountRestricted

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
        }
    }
}