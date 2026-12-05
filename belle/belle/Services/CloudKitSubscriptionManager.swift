import Foundation
import CloudKit

class CloudKitSubscriptionManager {
    static let shared = CloudKitSubscriptionManager()

    private let container: CKContainer
    private let privateDatabase: CKDatabase

    private init() {
        self.container = CKContainer(identifier: "iCloud.com.wenjiaqi.belle")
        self.privateDatabase = container.privateCloudDatabase
    }

    // MARK: - Subscription Management

    func createAllSubscriptions() async throws {
        // Retry with exponential backoff for transient errors
        let maxAttempts = 3
        var lastError: Error?

        for attempt in 1...maxAttempts {
            do {
                async let symptomSubscription = createSymptomEntrySubscription()
                async let patternSubscription = createPatternAnalysisSubscription()
                async let userSubscription = createUserSubscription()

                let (symptomResult, patternResult, userResult) = try await (symptomSubscription, patternSubscription, userSubscription)

                print("✅ All CloudKit subscriptions created successfully")
                print("🔔 SymptomEntry subscription: \(symptomResult.subscriptionID)")
                print("🔔 PatternAnalysis subscription: \(patternResult.subscriptionID)")
                print("🔔 User subscription: \(userResult.subscriptionID)")
                return
            } catch {
                lastError = error

                // Log detailed error information
                if let ckError = error as? CKError {
                    print("❌ CloudKit subscription error (attempt \(attempt)/\(maxAttempts)):")
                    print("   Code: \(ckError.code.rawValue)")
                    print("   Description: \(ckError.localizedDescription)")
                    print("   Error Type: \(ckError.code)")

                    // Check if this is a retryable error
                    switch ckError.code {
                    case .serverRejectedRequest, .requestRateLimited, .zoneBusy, .serviceUnavailable:
                        if attempt < maxAttempts {
                            let delay = pow(2.0, Double(attempt)) // 1s, 2s, 4s
                            print("⏳ Retrying in \(delay)s...")
                            try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                            continue
                        } else {
                            print("❌ Maximum retry attempts reached for CloudKit subscriptions")
                            throw error
                        }
                    default:
                        // Non-retryable error, throw immediately
                        print("❌ Non-retryable CloudKit error: \(ckError.localizedDescription)")
                        throw error
                    }
                } else {
                    // Non-CKError, throw immediately
                    print("❌ Unexpected error creating subscriptions: \(error.localizedDescription)")
                    throw error
                }
            }
        }

        // If we get here, all retries failed
        throw lastError ?? NSError(domain: "CloudKitSubscriptionManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to create subscriptions after \(maxAttempts) attempts"])
    }

    func deleteAllSubscriptions() async throws {
        async let symptomDeletion: Void = deleteSubscription("symptomEntryChanges")
        async let patternDeletion: Void = deleteSubscription("patternAnalysisChanges")
        async let userDeletion: Void = deleteSubscription("userChanges")

        let _ = try await (symptomDeletion, patternDeletion, userDeletion)

        print("✅ All CloudKit subscriptions deleted successfully")
    }

    // MARK: - Individual Subscriptions

    private func createSymptomEntrySubscription() async throws -> CKSubscription {
        print("🔔 Creating SymptomEntry subscription...")

        // Check if subscription already exists
        if try await subscriptionExists("symptomEntryChanges") {
            print("ℹ️ SymptomEntry subscription already exists")
            return try await getSubscription("symptomEntryChanges")
        }

        let subscription = CKQuerySubscription(
            recordType: "SymptomEntry",
            predicate: NSPredicate(value: true),
            subscriptionID: "symptomEntryChanges"
        )

        let notificationInfo = CKSubscription.NotificationInfo()
        notificationInfo.shouldSendContentAvailable = true
        notificationInfo.shouldBadge = false
        notificationInfo.soundName = nil
        subscription.notificationInfo = notificationInfo

        let savedSubscription = try await privateDatabase.save(subscription)
        print("✅ SymptomEntry subscription created")
        return savedSubscription
    }

    private func createPatternAnalysisSubscription() async throws -> CKSubscription {
        print("🔔 Creating PatternAnalysis subscription...")

        // Check if subscription already exists
        if try await subscriptionExists("patternAnalysisChanges") {
            print("ℹ️ PatternAnalysis subscription already exists")
            return try await getSubscription("patternAnalysisChanges")
        }

        let subscription = CKQuerySubscription(
            recordType: "PatternAnalysis",
            predicate: NSPredicate(value: true),
            subscriptionID: "patternAnalysisChanges"
        )

        let notificationInfo = CKSubscription.NotificationInfo()
        notificationInfo.shouldSendContentAvailable = true
        notificationInfo.shouldBadge = false
        notificationInfo.soundName = nil
        subscription.notificationInfo = notificationInfo

        let savedSubscription = try await privateDatabase.save(subscription)
        print("✅ PatternAnalysis subscription created")
        return savedSubscription
    }

    private func createUserSubscription() async throws -> CKSubscription {
        print("🔔 Creating User subscription...")

        // Check if subscription already exists
        if try await subscriptionExists("userChanges") {
            print("ℹ️ User subscription already exists")
            return try await getSubscription("userChanges")
        }

        let subscription = CKQuerySubscription(
            recordType: "User",
            predicate: NSPredicate(value: true),
            subscriptionID: "userChanges"
        )

        let notificationInfo = CKSubscription.NotificationInfo()
        notificationInfo.shouldSendContentAvailable = true
        notificationInfo.shouldBadge = false
        notificationInfo.soundName = nil
        subscription.notificationInfo = notificationInfo

        let savedSubscription = try await privateDatabase.save(subscription)
        print("✅ User subscription created")
        return savedSubscription
    }

    // MARK: - Subscription Management Helpers

    private func subscriptionExists(_ subscriptionID: String) async throws -> Bool {
        do {
            let _ = try await getSubscription(subscriptionID)
            return true
        } catch {
            if case CKError.unknownItem = error {
                return false
            }
            throw error
        }
    }

    private func getSubscription(_ subscriptionID: String) async throws -> CKSubscription {
        return try await privateDatabase.subscription(for: subscriptionID)
    }

    private func deleteSubscription(_ subscriptionID: String) async throws {
        do {
            let subscription = try await getSubscription(subscriptionID)
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                privateDatabase.delete(withSubscriptionID: subscription.subscriptionID) { _, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume()
                    }
                }
            }
            print("🗑️ Deleted subscription: \(subscriptionID)")
        } catch CKError.unknownItem {
            print("ℹ️ Subscription \(subscriptionID) does not exist, skipping deletion")
        } catch {
            print("❌ Failed to delete subscription \(subscriptionID): \(error)")
            throw error
        }
    }

    // MARK: - Zone Subscriptions for Advanced Sync

    func createZoneSubscriptions() async throws {
        // Create custom zones for better organization and sync performance
        async let symptomZone = createCustomZoneIfNeeded("SymptomZone")
        async let patternZone = createCustomZoneIfNeeded("PatternZone")
        async let userZone = createCustomZoneIfNeeded("UserZone")

        let _ = try await (symptomZone, patternZone, userZone)

        print("✅ Custom zones created/verified successfully")
    }

    private func createCustomZoneIfNeeded(_ zoneName: String) async throws -> CKRecordZone {
        let zoneID = CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)

        do {
            // Try to fetch the zone first
            let existingZone = try await privateDatabase.recordZone(for: zoneID)
            print("ℹ️ Zone \(zoneName) already exists")
            return existingZone
        } catch CKError.unknownItem {
            // Zone doesn't exist, create it
            print("📂 Creating zone: \(zoneName)")
            let newZone = CKRecordZone(zoneID: zoneID)
            return try await privateDatabase.save(newZone)
        }
    }

    // MARK: - Subscription Status

    func checkSubscriptionStatus() async throws -> [String: Bool] {
        let subscriptionIDs = ["symptomEntryChanges", "patternAnalysisChanges", "userChanges"]
        var status: [String: Bool] = [:]

        for subscriptionID in subscriptionIDs {
            do {
                let _ = try await getSubscription(subscriptionID)
                status[subscriptionID] = true
            } catch CKError.unknownItem {
                status[subscriptionID] = false
            } catch {
                print("❌ Error checking subscription \(subscriptionID): \(error)")
                status[subscriptionID] = false
            }
        }

        return status
    }
}
