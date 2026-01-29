import Foundation
import CloudKit

struct PatternAnalysis: Identifiable, Hashable, Codable {
    let id: UUID
    let userID: String
    let pattern: String
    let confidence: Double
    let timeframe: String
    let relatedBodyParts: [String]
    let createdAt: Date
    var cloudKitRecordID: CKRecord.ID?

    init(userID: String, pattern: String, confidence: Double, timeframe: String, relatedBodyParts: [String]) {
        self.id = UUID()
        self.userID = userID
        self.pattern = pattern
        self.confidence = confidence
        self.timeframe = timeframe
        self.relatedBodyParts = relatedBodyParts
        self.createdAt = Date()
        self.cloudKitRecordID = nil
    }

    // For CloudKit integration
    init(id: UUID, userID: String, pattern: String, confidence: Double, timeframe: String, relatedBodyParts: [String], createdAt: Date, cloudKitRecordID: CKRecord.ID? = nil) {
        self.id = id
        self.userID = userID
        self.pattern = pattern
        self.confidence = confidence
        self.timeframe = timeframe
        self.relatedBodyParts = relatedBodyParts
        self.createdAt = createdAt
        self.cloudKitRecordID = cloudKitRecordID
    }

    // Computed property for confidence level description
    var confidenceLevel: String {
        switch confidence {
        case 0.0..<0.3:
            return "Low"
        case 0.3..<0.7:
            return "Medium"
        case 0.7..<0.9:
            return "High"
        case 0.9...1.0:
            return "Very High"
        default:
            return "Unknown"
        }
    }

    // MARK: - Codable Support

    enum CodingKeys: String, CodingKey {
        case id
        case userID
        case pattern
        case confidence
        case timeframe
        case relatedBodyParts
        case createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        userID = try container.decode(String.self, forKey: .userID)
        pattern = try container.decode(String.self, forKey: .pattern)
        confidence = try container.decode(Double.self, forKey: .confidence)
        timeframe = try container.decode(String.self, forKey: .timeframe)
        relatedBodyParts = try container.decode([String].self, forKey: .relatedBodyParts)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        cloudKitRecordID = nil // Not stored in Codable
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(userID, forKey: .userID)
        try container.encode(pattern, forKey: .pattern)
        try container.encode(confidence, forKey: .confidence)
        try container.encode(timeframe, forKey: .timeframe)
        try container.encode(relatedBodyParts, forKey: .relatedBodyParts)
        try container.encode(createdAt, forKey: .createdAt)
        // cloudKitRecordID is not encoded
    }

    // Mock patterns for development
    static let mockPatterns: [PatternAnalysis] = [
        PatternAnalysis(
            userID: "mock-user-123",
            pattern: "头部疼痛在工作日的下午更为常见，可能与工作压力和长时间屏幕使用有关",
            confidence: 0.85,
            timeframe: "过去30天",
            relatedBodyParts: ["head", "neck", "shoulders"]
        ),
        PatternAnalysis(
            userID: "mock-user-123",
            pattern: "左肩疼痛在运动后24小时内加重，可能与运动强度或姿势不当有关",
            confidence: 0.72,
            timeframe: "过去2周",
            relatedBodyParts: ["left_shoulder", "left_arm", "upper_back"]
        ),
        PatternAnalysis(
            userID: "mock-user-123",
            pattern: "膝关节疼痛在阴雨天加重，可能与气压变化和湿度有关",
            confidence: 0.68,
            timeframe: "过去3个月",
            relatedBodyParts: ["right_knee", "left_knee", "lower_back"]
        )
    ]
}