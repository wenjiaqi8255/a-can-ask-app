import Foundation

struct SymptomEntry: Identifiable, Codable {
    let id: UUID
    let bodyPart: String
    let painLevel: Int
    let timestamp: Date
    let llmAnalysis: String
    let userID: String

    init(bodyPart: String, painLevel: Int, llmAnalysis: String, userID: String) {
        self.id = UUID()
        self.bodyPart = bodyPart
        self.painLevel = painLevel
        self.timestamp = Date()
        self.llmAnalysis = llmAnalysis
        self.userID = userID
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