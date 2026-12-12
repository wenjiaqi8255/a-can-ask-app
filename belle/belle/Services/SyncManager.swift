import Foundation
import CloudKit
import Combine
import BackgroundTasks

class SyncManager: ObservableObject {
    static let shared = SyncManager()

    private let cloudKitRepository: CloudKitRepositoryProtocol
    private let keychainService: KeychainServiceProtocol
    private var cancellables = Set<AnyCancellable>()

    // Offline queue
    @Published var pendingOperations: [PendingOperation] = []
    @Published var isSyncing = false
    @Published var lastSyncDate: Date?
    @Published var syncError: String?

    // Background task identifiers
    private let backgroundSyncTaskIdentifier = "com.wenjiaqi.belle.background-sync"

    private init(
        cloudKitRepository: CloudKitRepositoryProtocol = CloudKitRepository(),
        keychainService: KeychainServiceProtocol = KeychainService()
    ) {
        self.cloudKitRepository = cloudKitRepository
        self.keychainService = keychainService
        loadPendingOperations()
        loadLastSyncDate()
        setupBackgroundTasks()
    }

    // MARK: - Public Methods

    func syncAll() async {
        #if DEBUG
        // demo 态硬禁云同步，避免假会话触发真实 CloudKit 请求。
        if DemoModeConfig.isActive {
            print("[Demo] syncAll skipped")
            return
        }
        #endif

        await MainActor.run {
            isSyncing = true
            syncError = nil
        }

        defer {
            Task { @MainActor in
                isSyncing = false
            }
        }

        do {
            // Check account status first
            let isAccountAvailable = try await cloudKitRepository.checkAccountStatus()
            guard isAccountAvailable else {
                throw SyncError.accountNotAvailable
            }

            // Process pending operations
            await processPendingOperations()

            // Update last sync date
            await MainActor.run {
                lastSyncDate = Date()
                saveLastSyncDate()
            }

            print("✅ Sync completed successfully")

        } catch {
            await MainActor.run {
                syncError = error.localizedDescription
            }
            print("❌ Sync failed: \(error)")
        }
    }

    func addPendingOperation(_ operation: PendingOperation) {
        Task { @MainActor in
            pendingOperations.append(operation)
            savePendingOperations()
        }
    }

    func clearPendingOperations() {
        Task { @MainActor in
            pendingOperations.removeAll()
            savePendingOperations()
        }
    }

    // MARK: - Private Methods

    private func processPendingOperations() async {
        let operations = await MainActor.run { pendingOperations }
        var failedOperations: [PendingOperation] = []

        for operation in operations {
            do {
                try await processOperation(operation)
                print("✅ Processed pending operation: \(operation.type)")
            } catch {
                print("❌ Failed to process operation \(operation.type): \(error)")
                failedOperations.append(operation)
            }
        }

        // Update pending operations list
        await MainActor.run {
            self.pendingOperations = failedOperations
            savePendingOperations()
        }
    }

    private func processOperation(_ operation: PendingOperation) async throws {
        switch operation.type {
        case .saveSymptomEntry:
            guard let data = operation.data,
                  let entryData = try? JSONDecoder().decode(SymptomEntry.self, from: data) else {
                throw SyncError.invalidOperationData
            }
            _ = try await cloudKitRepository.saveSymptomEntry(entryData)

        case .deleteSymptomEntry:
            guard let data = operation.data,
                  let entryData = try? JSONDecoder().decode(SymptomEntry.self, from: data) else {
                throw SyncError.invalidOperationData
            }
            try await cloudKitRepository.deleteSymptomEntry(entryData)

        case .savePatternAnalysis:
            guard let data = operation.data,
                  let analysisData = try? JSONDecoder().decode(PatternAnalysis.self, from: data) else {
                throw SyncError.invalidOperationData
            }
            _ = try await cloudKitRepository.savePatternAnalysis(analysisData)

        case .saveUser:
            guard let data = operation.data,
                  let userData = try? JSONDecoder().decode(User.self, from: data) else {
                throw SyncError.invalidOperationData
            }
            _ = try await cloudKitRepository.saveUser(userData)
        }
    }

    // MARK: - Background Task Management

    private func setupBackgroundTasks() {
        #if DEBUG
        // demo 态不注册后台同步、不创建 CloudKit 订阅（启动时零网络）。
        if DemoModeConfig.isActive {
            print("[Demo] background sync disabled")
            return
        }
        #endif

        // Register background sync task
        BGTaskScheduler.shared.register(forTaskWithIdentifier: backgroundSyncTaskIdentifier, using: nil) { task in
            self.handleBackgroundSync(task as! BGAppRefreshTask)
        }

        // Set up CloudKit subscriptions for real-time sync
        Task {
            do {
                try await CloudKitSubscriptionManager.shared.createAllSubscriptions()
                print("✅ CloudKit subscriptions set up successfully")
            } catch {
                // Enhanced error logging for CloudKit subscription failures
                print("❌ Failed to set up CloudKit subscriptions: \(error)")

                // Log detailed error information if it's a CKError
                if let ckError = error as? CKError {
                    print("📋 CloudKit Error Details:")
                    print("   Error Code: \(ckError.code.rawValue)")
                    print("   Error Domain: \(ckError.localizedDescription)")
                    print("   Error Type: \(ckError.code)")

                    // Log specific recommendations based on error type
                    switch ckError.code {
                    case .serverRejectedRequest:
                        print("   ℹ️ Server rejected the subscription request (possibly due to rate limiting or invalid parameters)")
                        print("   💡 App will continue with mock CloudKit service for development")

                    case .badContainer:
                        print("   ℹ️ CloudKit container 'iCloud.com.wenjiaqi.belle' not found or not configured")
                        print("   💡 Please verify container exists in CloudKit Dashboard")
                        print("   💡 App will continue with mock CloudKit service for development")

                    case .networkFailure, .networkUnavailable:
                        print("   ℹ️ Network connectivity issue")
                        print("   💡 Subscriptions will be retried on next app launch")

                    default:
                        print("   ℹ️ Unexpected CloudKit error occurred")
                        print("   💡 App will continue with mock CloudKit service for development")
                    }
                } else {
                    print("   ℹ️ Non-CloudKit error: \(error.localizedDescription)")
                }

                // Continue gracefully - app will use mock service for development
                print("ℹ️ App will continue functioning with mock CloudKit service")
            }
        }

        // Schedule initial background sync
        scheduleBackgroundSync()
    }

    private func handleBackgroundSync(_ task: BGAppRefreshTask) {
        let operation = BlockOperation {
            Task {
                await self.syncAll()
                task.setTaskCompleted(success: true)
            }
        }

        task.expirationHandler = {
            operation.cancel()
            task.setTaskCompleted(success: false)
        }

        let queue = OperationQueue()
        queue.addOperation(operation)
    }

    func scheduleBackgroundSync() {
        let request = BGAppRefreshTaskRequest(identifier: backgroundSyncTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 15 minutes from now

        do {
            try BGTaskScheduler.shared.submit(request)
            print("✅ Background sync scheduled successfully")
        } catch {
            print("❌ Failed to schedule background sync: \(error)")
        }
    }

    // MARK: - Remote Notification Handling

    func handleRemoteNotification(_ userInfo: [AnyHashable: Any]) async {
        guard let cloudKitNotification = CKNotification(fromRemoteNotificationDictionary: userInfo) else {
            print("⚠️ Notification is not a CloudKit notification")
            return
        }

        print("🔔 Received CloudKit notification: \(cloudKitNotification.notificationType)")

        switch cloudKitNotification.notificationType {
        case .query:
            print("📱 CloudKit query notification - triggering sync")
            await syncAll()
        case .recordZone:
            print("📂 CloudKit zone notification - triggering sync")
            await syncAll()
        case .database:
            print("🗄️ CloudKit database notification - triggering sync")
            await syncAll()
        @unknown default:
            print("❓ Unknown CloudKit notification type")
        }
    }

    // MARK: - Persistence

    private let pendingOperationsKey = "pendingOperations"
    private let lastSyncDateKey = "lastSyncDate"

    private func savePendingOperations() {
        do {
            let data = try JSONEncoder().encode(pendingOperations)
            try keychainService.store(data, forKey: pendingOperationsKey)
        } catch {
            print("❌ Failed to save pending operations: \(error)")
        }
    }

    private func loadPendingOperations() {
        do {
            guard let data: Data = try keychainService.retrieve(Data.self, forKey: pendingOperationsKey) else {
                return
            }
            let operations = try JSONDecoder().decode([PendingOperation].self, from: data)
            self.pendingOperations = operations
        } catch {
            print("⚠️ Failed to load pending operations: \(error)")
        }
    }

    private func saveLastSyncDate() {
        do {
            guard let lastSyncDate = lastSyncDate else { return }
            let data = try JSONEncoder().encode(lastSyncDate)
            try keychainService.store(data, forKey: lastSyncDateKey)
        } catch {
            print("❌ Failed to save last sync date: \(error)")
        }
    }

    private func loadLastSyncDate() {
        do {
            guard let data: Data = try keychainService.retrieve(Data.self, forKey: lastSyncDateKey) else {
                return
            }
            let date = try JSONDecoder().decode(Date.self, from: data)
            self.lastSyncDate = date
        } catch {
            print("⚠️ Failed to load last sync date: \(error)")
        }
    }

    func syncPendingChanges() async throws {
        guard !pendingOperations.isEmpty else { return }

        do {
            let operations = pendingOperations
            pendingOperations.removeAll()

            for operation in operations {
                switch operation.type {
                case .saveSymptomEntry:
                    guard let entryData = operation.data,
                          let entry = try? JSONDecoder().decode(SymptomEntry.self, from: entryData) else {
                        continue
                    }
                    // Try to save the entry
                    let _ = try await cloudKitRepository.saveSymptomEntry(entry)
                case .deleteSymptomEntry:
                    guard let entryData = operation.data,
                          let entry = try? JSONDecoder().decode(SymptomEntry.self, from: entryData) else {
                        continue
                    }
                    // Try to delete the entry
                    try await cloudKitRepository.deleteSymptomEntry(entry)
                case .savePatternAnalysis:
                    guard let analysisData = operation.data,
                          let analysis = try? JSONDecoder().decode(PatternAnalysis.self, from: analysisData) else {
                        continue
                    }
                    // Try to save the analysis
                    let _ = try await cloudKitRepository.savePatternAnalysis(analysis)
                case .saveUser:
                    guard let userData = operation.data,
                          let user = try? JSONDecoder().decode(User.self, from: userData) else {
                        continue
                    }
                    // Try to save the user
                    let _ = try await cloudKitRepository.saveUser(user)
                }
            }
        } catch {
            // Re-add operations if sync failed
            // pendingOperations = operations // This could be implemented if needed
            throw error
        }
    }
}

// MARK: - Pending Operation Model

struct PendingOperation: Identifiable, Codable {
    let id: UUID
    let type: OperationType
    let data: Data?
    let timestamp: Date

    enum OperationType: String, Codable, CaseIterable {
        case saveSymptomEntry = "saveSymptomEntry"
        case deleteSymptomEntry = "deleteSymptomEntry"
        case savePatternAnalysis = "savePatternAnalysis"
        case saveUser = "saveUser"
    }

    init(type: OperationType, data: Data? = nil) {
        self.id = UUID()
        self.type = type
        self.data = data
        self.timestamp = Date()
    }
}

// MARK: - Sync Error Types

enum SyncError: LocalizedError {
    case accountNotAvailable
    case invalidOperationData
    case operationFailed(String)
    case backgroundTaskFailed

    var errorDescription: String? {
        switch self {
        case .accountNotAvailable:
            return "iCloud account is not available for synchronization."
        case .invalidOperationData:
            return "Invalid operation data for synchronization."
        case .operationFailed(let message):
            return "Synchronization operation failed: \(message)"
        case .backgroundTaskFailed:
            return "Background synchronization task failed."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .accountNotAvailable:
            return "Please check your iCloud settings and ensure you're signed in."
        case .invalidOperationData:
            return "Please try performing the operation again."
        case .operationFailed:
            return "Please try again later or check your internet connection."
        case .backgroundTaskFailed:
            return "Please ensure background app refresh is enabled for this app."
        }
    }
}

// MARK: - CloudKit Service Integration

extension CloudKitService: CloudKitRepositoryProtocol {
    func saveSymptomEntry(_ entry: SymptomEntry) async throws -> SymptomEntry {
        // Use the repository to save and return the entry
        let repository = CloudKitRepository()
        return try await repository.saveSymptomEntry(entry)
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

    func saveUser(_ user: User) async throws -> User {
        // Implement user saving logic if needed
        throw CloudKitError.saveError(URLError(.unsupportedURL))
    }

    func fetchUser(_ userID: String) async throws -> User? {
        // Implement user fetching logic if needed
        return nil
    }

    func updateUser(_ user: User) async throws -> User {
        return try await saveUser(user)
    }

    func savePatternAnalysis(_ analysis: PatternAnalysis) async throws -> PatternAnalysis {
        // Use the repository to save and return the analysis
        let repository = CloudKitRepository()
        return try await repository.savePatternAnalysis(analysis)
    }

    func deletePatternAnalysis(_ analysis: PatternAnalysis) async throws {
        // Implement deletion logic if needed
        throw CloudKitError.deleteError(URLError(.unsupportedURL))
    }

    func syncPendingChanges() async throws {
        // Use SyncManager to handle pending operations
        try await SyncManager.shared.syncPendingChanges()
    }
}