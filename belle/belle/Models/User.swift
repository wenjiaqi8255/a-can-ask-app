import Foundation
import CloudKit

struct User: Identifiable, Equatable, Codable {
    let id: String // Apple ID user identifier
    let createdAt: Date
    var preferredLanguage: String
    var notificationsEnabled: Bool
    var cloudKitRecordID: CKRecord.ID?

    init(id: String, preferredLanguage: String = "en", notificationsEnabled: Bool = true) {
        self.id = id
        self.createdAt = Date()
        self.preferredLanguage = preferredLanguage
        self.notificationsEnabled = notificationsEnabled
        self.cloudKitRecordID = nil
    }

    // For CloudKit integration
    init(id: String, createdAt: Date, preferredLanguage: String, notificationsEnabled: Bool, cloudKitRecordID: CKRecord.ID? = nil) {
        self.id = id
        self.createdAt = createdAt
        self.preferredLanguage = preferredLanguage
        self.notificationsEnabled = notificationsEnabled
        self.cloudKitRecordID = cloudKitRecordID
    }

    // MARK: - Codable Support

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt
        case preferredLanguage
        case notificationsEnabled
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        preferredLanguage = try container.decode(String.self, forKey: .preferredLanguage)
        notificationsEnabled = try container.decode(Bool.self, forKey: .notificationsEnabled)
        cloudKitRecordID = nil // Not stored in Codable
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(preferredLanguage, forKey: .preferredLanguage)
        try container.encode(notificationsEnabled, forKey: .notificationsEnabled)
        // cloudKitRecordID is not encoded
    }

    // Mock user for development
    static let mockUser = User(
        id: "mock-user-123",
        preferredLanguage: "en",
        notificationsEnabled: true
    )
}

// User settings model for app preferences
struct UserSettings: Codable {
    var language: String
    var notificationsEnabled: Bool
    var darkModeEnabled: Bool
    var hapticFeedbackEnabled: Bool

    init() {
        self.language = "en"
        self.notificationsEnabled = true
        self.darkModeEnabled = false
        self.hapticFeedbackEnabled = true
    }
}