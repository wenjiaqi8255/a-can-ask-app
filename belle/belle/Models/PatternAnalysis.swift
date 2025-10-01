import Foundation

struct PatternAnalysis: Identifiable, Codable, Hashable {
    let id: UUID
    let userID: String
    let pattern: String
    let confidence: Double
    let timeframe: String
    let relatedBodyParts: [String]
    let createdAt: Date

    init(userID: String, pattern: String, confidence: Double, timeframe: String, relatedBodyParts: [String]) {
        self.id = UUID()
        self.userID = userID
        self.pattern = pattern
        self.confidence = confidence
        self.timeframe = timeframe
        self.relatedBodyParts = relatedBodyParts
        self.createdAt = Date()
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