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
    private let container = CKContainer(identifier: "iCloud.com.wenjiaqi.belle")
    private let privateDatabase: CKDatabase
    private let repository: CloudKitRepositoryProtocol

    @Published var isLoading = false
    @Published var errorMessage: String?

    init(repository: CloudKitRepositoryProtocol? = nil) {
        self.repository = repository ?? CloudKitRepository()
        self.privateDatabase = container.privateCloudDatabase
    }

    // MARK: - SymptomEntry Operations

    func fetchSymptomEntries(for userID: String) async throws -> [SymptomEntry] {
        isLoading = true
        defer { isLoading = false }

        do {
            return try await repository.fetchSymptomEntries(for: userID)
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }

    func saveSymptomEntry(_ entry: SymptomEntry) async throws {
        isLoading = true
        defer { isLoading = false }

        do {
            let _ = try await repository.saveSymptomEntry(entry)
            print("✅ SymptomEntry saved successfully to CloudKit")
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }

    func deleteSymptomEntry(_ entry: SymptomEntry) async throws {
        isLoading = true
        defer { isLoading = false }

        do {
            try await repository.deleteSymptomEntry(entry)
            print("✅ SymptomEntry deleted successfully from CloudKit")
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }

    // MARK: - PatternAnalysis Operations

    func fetchPatternAnalyses(for userID: String) async throws -> [PatternAnalysis] {
        isLoading = true
        defer { isLoading = false }

        do {
            return try await repository.fetchPatternAnalyses(for: userID)
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }

    func savePatternAnalysis(_ analysis: PatternAnalysis) async throws {
        isLoading = true
        defer { isLoading = false }

        do {
            let _ = try await repository.savePatternAnalysis(analysis)
            print("✅ PatternAnalysis saved successfully to CloudKit")
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }
}

// MARK: - Account Status

extension CloudKitService {
    func checkAccountStatus() async throws -> Bool {
        do {
            let status = try await container.accountStatus()
            return status == .available
        } catch {
            errorMessage = "iCloud account is not available: \(error.localizedDescription)"
            throw CloudKitError.accountNotAvailable
        }
    }
}