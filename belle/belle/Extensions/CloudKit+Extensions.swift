import Foundation
import CloudKit

// MARK: - SymptomEntry CloudKit Extensions

extension SymptomEntry {
    func toCKRecord() -> CKRecord {
        let recordID: CKRecord.ID
        if let existingRecordID = cloudKitRecordID {
            recordID = existingRecordID
        } else {
            recordID = CKRecord.ID(recordName: id.uuidString)
        }

        let record = CKRecord(recordType: "SymptomEntry", recordID: recordID)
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

        let entry = SymptomEntry(
            id: UUID(uuidString: record.recordID.recordName) ?? UUID(),
            bodyPart: bodyPart,
            painLevel: painLevel,
            timestamp: timestamp,
            llmAnalysis: llmAnalysis,
            userID: userID,
            cloudKitRecordID: record.recordID
        )

        return entry
    }
}

// MARK: - User CloudKit Extensions

extension User {
    func toCKRecord() -> CKRecord {
        let recordID: CKRecord.ID
        if let existingRecordID = cloudKitRecordID {
            recordID = existingRecordID
        } else {
            recordID = CKRecord.ID(recordName: id)
        }

        let record = CKRecord(recordType: "User", recordID: recordID)
        record["id"] = id
        record["createdAt"] = createdAt
        record["preferredLanguage"] = preferredLanguage
        record["notificationsEnabled"] = notificationsEnabled

        return record
    }

    static func fromCKRecord(_ record: CKRecord) -> User? {
        guard let id = record["id"] as? String,
              let createdAt = record["createdAt"] as? Date,
              let preferredLanguage = record["preferredLanguage"] as? String,
              let notificationsEnabled = record["notificationsEnabled"] as? Bool else {
            return nil
        }

        let user = User(
            id: id,
            createdAt: createdAt,
            preferredLanguage: preferredLanguage,
            notificationsEnabled: notificationsEnabled,
            cloudKitRecordID: record.recordID
        )

        return user
    }
}

// MARK: - PatternAnalysis CloudKit Extensions

extension PatternAnalysis {
    func toCKRecord() -> CKRecord {
        let recordID: CKRecord.ID
        if let existingRecordID = cloudKitRecordID {
            recordID = existingRecordID
        } else {
            recordID = CKRecord.ID(recordName: id.uuidString)
        }

        let record = CKRecord(recordType: "PatternAnalysis", recordID: recordID)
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

        let analysis = PatternAnalysis(
            id: UUID(uuidString: record.recordID.recordName) ?? UUID(),
            userID: userID,
            pattern: pattern,
            confidence: confidence,
            timeframe: timeframe,
            relatedBodyParts: relatedBodyParts,
            createdAt: createdAt,
            cloudKitRecordID: record.recordID
        )

        return analysis
    }
}

// MARK: - CloudKit Error Helpers

extension CKError {
    var isRetryable: Bool {
        switch self.code {
        case .networkUnavailable, .networkFailure, .serviceUnavailable, .requestRateLimited:
            return true
        case .zoneNotFound, .userDeletedZone, .managedAccountRestricted, .accountTemporarilyUnavailable:
            return false
        default:
            return false
        }
    }

    var isRecoverable: Bool {
        switch self.code {
        case .networkUnavailable, .networkFailure, .serviceUnavailable, .requestRateLimited, .zoneBusy:
            return true
        case .userDeletedZone, .managedAccountRestricted, .accountTemporarilyUnavailable:
            return false
        default:
            return true // Most CloudKit errors are recoverable
        }
    }
}

// MARK: - CloudKit Subscription Helpers

// Note: CloudKitSubscriptionManager is implemented in Services/CloudKitSubscriptionManager.swift