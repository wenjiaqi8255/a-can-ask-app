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

        // Log container configuration for debugging
        print("☁️ [CloudKitService] Initialized with container: iCloud.com.wenjiaqi.belle")
        print("⚠️ [CloudKitService] IMPORTANT: CloudKit container must be configured in Apple Developer Portal")
        print("⚠️ [CloudKitService] See docs/SETUP_GUIDE.md for CloudKit setup instructions")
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
            print("☁️ [CloudKitService] Account status: \(status.rawValue)")

            switch status {
            case .available:
                print("✅ [CloudKitService] iCloud account is available")
                return true
            case .noAccount:
                let error = "No iCloud account found. Please sign in to iCloud in Settings."
                errorMessage = error
                print("❌ [CloudKitService] \(error)")
                throw CloudKitError.accountNotAvailable
            case .restricted:
                let error = "iCloud access is restricted on this device."
                errorMessage = error
                print("❌ [CloudKitService] \(error)")
                throw CloudKitError.accountNotAvailable
            case .couldNotDetermine:
                let error = "Could not determine iCloud account status."
                errorMessage = error
                print("⚠️ [CloudKitService] \(error)")
                throw CloudKitError.accountNotAvailable
            case .temporarilyUnavailable:
                let error = "iCloud is temporarily unavailable. Please try again later."
                errorMessage = error
                print("⚠️ [CloudKitService] \(error)")
                throw CloudKitError.accountNotAvailable
            @unknown default:
                let error = "Unknown iCloud account status."
                errorMessage = error
                print("❌ [CloudKitService] \(error)")
                throw CloudKitError.accountNotAvailable
            }
        } catch {
            // Check for specific CloudKit errors
            let nsError = error as NSError

            if nsError.domain == CKErrorDomain {
                let ckError = CKError(_nsError: nsError)

                switch ckError.code {
                case .badContainer:
                    let error = """
                    ⚠️ CloudKit Container Configuration Error ⚠️

                    The CloudKit container 'iCloud.com.wenjiaqi.belle' is not properly configured.

                    FIX STEPS:
                    1. Go to https://icloud.developer.apple.com
                    2. Sign in with your Apple Developer account
                    3. Click on "Containers" in the left sidebar
                    4. Click the "+" button to create a new container
                    5. Enter container ID: iCloud.com.wenjiaqi.belle
                    6. Select "Development" environment
                    7. Click "Create"
                    8. Wait for container to be provisioned (may take a few minutes)
                    9. Rebuild and run the app

                    For detailed instructions, see docs/SETUP_GUIDE.md
                    """
                    errorMessage = error
                    print("❌ [CloudKitService] \(error)")
                    throw CloudKitError.containerNotConfigured

                case .notAuthenticated:
                    let error = "Not authenticated with iCloud. Please sign in to iCloud."
                    errorMessage = error
                    print("❌ [CloudKitService] \(error)")
                    throw CloudKitError.accountNotAvailable

                case .networkFailure, .networkUnavailable:
                    let error = "Network error. Please check your internet connection."
                    errorMessage = error
                    print("❌ [CloudKitService] \(error)")
                    throw CloudKitError.networkFailure

                case .requestRateLimited:
                    let error = "CloudKit request rate limited. Please try again later."
                    errorMessage = error
                    print("⚠️ [CloudKitService] \(error)")
                    throw CloudKitError.rateLimited

                default:
                    errorMessage = "CloudKit error: \(error.localizedDescription)"
                    print("❌ [CloudKitService] CloudKit error: \(ckError.code.rawValue) - \(error.localizedDescription)")
                    throw error
                }
            } else {
                errorMessage = "iCloud account is not available: \(error.localizedDescription)"
                print("❌ [CloudKitService] Non-CloudKit error: \(error.localizedDescription)")
                throw CloudKitError.accountNotAvailable
            }
        }
    }
}