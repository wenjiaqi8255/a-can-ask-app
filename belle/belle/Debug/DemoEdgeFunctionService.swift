#if DEBUG
import Foundation
import Combine

/// Demo 态专用 EdgeFunction stub：不发任何网络请求，返回确定性文案。
/// 结构照 belleTests/MockEdgeFunctionService.swift，但放在 app target 内，供 `-demoData` 启动使用。
final class DemoEdgeFunctionService: EdgeFunctionServiceProtocol, ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?

    func analyzeSymptom(bodyPart: String, painLevel: Int, history: [SymptomEntry]) async throws -> String {
        isLoading = true
        defer { isLoading = false }

        return """
        Based on the reported pain level of \(painLevel)/10 in the \(bodyPart.replacingOccurrences(of: "_", with: " ")) area:

        **Possible causes**
        - Muscle strain or tension
        - Overuse or repetitive motion

        **Suggestions**
        - Rest the affected area and keep moving gently
        - Monitor changes over the next 24–48 hours

        *Demo data — not medical advice.*
        """
    }

    func generatePatternAnalysis(userID: String, entries: [SymptomEntry]) async throws -> [PatternAnalysis] {
        isLoading = true
        defer { isLoading = false }

        guard entries.count > 1 else { return [] }

        let counts = Dictionary(grouping: entries, by: \.bodyPart)
            .mapValues(\.count)
            .sorted { $0.value > $1.value }
        let averagePain = Double(entries.reduce(0) { $0 + $1.painLevel }) / Double(entries.count)
        let topPart = counts.first?.key.replacingOccurrences(of: "_", with: " ") ?? "unknown"

        return [
            PatternAnalysis(
                userID: userID,
                pattern: "Most frequent symptoms occur in \(topPart)",
                confidence: 0.85,
                timeframe: "last 30 days",
                relatedBodyParts: Array(counts.prefix(3).map(\.key))
            ),
            PatternAnalysis(
                userID: userID,
                pattern: "Average pain intensity: \(String(format: "%.1f", averagePain))/10",
                confidence: 0.90,
                timeframe: "all entries",
                relatedBodyParts: []
            )
        ]
    }
}
#endif