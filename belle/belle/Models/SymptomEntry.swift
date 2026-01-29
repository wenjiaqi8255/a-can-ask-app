import Foundation
import CloudKit

struct SymptomEntry: Identifiable, Codable {
    let id: UUID
    let bodyPart: String
    let painLevel: Int
    let timestamp: Date
    let llmAnalysis: String
    let userID: String
    var cloudKitRecordID: CKRecord.ID?

    init(bodyPart: String, painLevel: Int, llmAnalysis: String, userID: String) {
        self.id = UUID()
        self.bodyPart = bodyPart
        self.painLevel = painLevel
        self.timestamp = Date()
        self.llmAnalysis = llmAnalysis
        self.userID = userID
        self.cloudKitRecordID = nil
    }

    // For CloudKit integration
    init(id: UUID, bodyPart: String, painLevel: Int, timestamp: Date, llmAnalysis: String, userID: String, cloudKitRecordID: CKRecord.ID? = nil) {
        self.id = id
        self.bodyPart = bodyPart
        self.painLevel = painLevel
        self.timestamp = timestamp
        self.llmAnalysis = llmAnalysis
        self.userID = userID
        self.cloudKitRecordID = cloudKitRecordID
    }

    // Validation for pain level (1-10 scale)
    var isValidPainLevel: Bool {
        return painLevel >= 1 && painLevel <= 10
    }

    // Computed property for pain severity description
    var painSeverity: String {
        switch painLevel {
        case 1...3:
            return "Mild"
        case 4...6:
            return "Moderate"
        case 7...8:
            return "Severe"
        case 9...10:
            return "Very Severe"
        default:
            return "Unknown"
        }
    }

    // MARK: - Codable Support

    enum CodingKeys: String, CodingKey {
        case id
        case bodyPart
        case painLevel
        case timestamp
        case llmAnalysis
        case userID
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        bodyPart = try container.decode(String.self, forKey: .bodyPart)
        painLevel = try container.decode(Int.self, forKey: .painLevel)
        timestamp = try container.decode(Date.self, forKey: .timestamp)
        llmAnalysis = try container.decode(String.self, forKey: .llmAnalysis)
        userID = try container.decode(String.self, forKey: .userID)
        cloudKitRecordID = nil // Not stored in Codable
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(bodyPart, forKey: .bodyPart)
        try container.encode(painLevel, forKey: .painLevel)
        try container.encode(timestamp, forKey: .timestamp)
        try container.encode(llmAnalysis, forKey: .llmAnalysis)
        try container.encode(userID, forKey: .userID)
        // cloudKitRecordID is not encoded
    }
}

// Mock data for testing and development
extension SymptomEntry {
    static let mockEntries: [SymptomEntry] = [
        SymptomEntry(
            bodyPart: "head",
            painLevel: 6,
            llmAnalysis: "Moderate headache可能与压力或睡眠不足有关。建议保持充足休息，适当饮水。",
            userID: "mock-user-123"
        ),
        SymptomEntry(
            bodyPart: "left_shoulder",
            painLevel: 4,
            llmAnalysis: "轻度肩部疼痛可能由于长时间保持同一姿势引起。建议定期休息和伸展运动。",
            userID: "mock-user-123"
        ),
        SymptomEntry(
            bodyPart: "right_knee",
            painLevel: 7,
            llmAnalysis: "中度膝痛可能与过度使用或轻微损伤有关。建议减少负重活动，适当冷敷。",
            userID: "mock-user-123"
        )
    ]
}