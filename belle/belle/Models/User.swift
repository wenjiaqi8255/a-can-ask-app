import Foundation

struct User: Identifiable, Codable {
    let id: String // Apple ID user identifier
    let createdAt: Date
    var preferredLanguage: String
    var notificationsEnabled: Bool

    init(id: String, preferredLanguage: String = "en", notificationsEnabled: Bool = true) {
        self.id = id
        self.createdAt = Date()
        self.preferredLanguage = preferredLanguage
        self.notificationsEnabled = notificationsEnabled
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