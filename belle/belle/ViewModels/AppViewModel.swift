import Foundation
import Combine

@MainActor
class AppViewModel: ObservableObject {
    @Published var currentUser: User?
    @Published var symptomHistory: [SymptomEntry] = []
    @Published var patterns: [PatternAnalysis] = []
    @Published var selectedBodyPart: String?
    @Published var isAnalyzing = false
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let cloudKitService: CloudKitServiceProtocol
    private let edgeFunctionService: EdgeFunctionServiceProtocol
    private var cancellables = Set<AnyCancellable>()

    init(
        cloudKitService: CloudKitServiceProtocol? = nil,
        edgeFunctionService: EdgeFunctionServiceProtocol? = nil
    ) {
        // Create services on main actor to avoid isolation warnings
        if let cloudKitService = cloudKitService, let edgeFunctionService = edgeFunctionService {
            self.cloudKitService = cloudKitService
            self.edgeFunctionService = edgeFunctionService
        } else {
            // Create default services synchronously
            #if DEBUG
            // Use mock services for development/testing
            self.cloudKitService = MockCloudKitService()
            if DemoModeConfig.isActive {
                // Demo 态不发真实 LLM 请求
                self.edgeFunctionService = DemoEdgeFunctionService()
            } else {
                self.edgeFunctionService = EdgeFunctionService()
            }
            #else
            // Use real CloudKit service for production
            self.cloudKitService = CloudKitService()
            self.edgeFunctionService = EdgeFunctionService()
            #endif
        }
        setupSubscriptions()
    }

    // MARK: - User Management

    func setCurrentUser(_ user: User) {
        currentUser = user
        loadUserData()
    }

    private func loadUserData() {
        guard let user = currentUser else { return }

        isLoading = true
        errorMessage = nil

        Task {
            do {
                // Load symptom history
                let entries = try await cloudKitService.fetchSymptomEntries(for: user.id)
                let analyses = try await cloudKitService.fetchPatternAnalyses(for: user.id)

                symptomHistory = entries
                patterns = analyses
                isLoading = false
            } catch {
                errorMessage = error.localizedDescription
                isLoading = false
            }
        }
    }

    // MARK: - Symptom Entry

    func submitSymptomEntry(bodyPart: String, painLevel: Int) async {
        guard let user = currentUser else {
            errorMessage = "No user logged in"
            return
        }

        isAnalyzing = true
        errorMessage = nil

        do {
            // Get recent history for context
            let history = try await cloudKitService.fetchSymptomEntries(for: user.id)

            // Get LLM analysis
            let analysis = try await edgeFunctionService.analyzeSymptom(
                bodyPart: bodyPart,
                painLevel: painLevel,
                history: Array(history.prefix(10)) // Use last 10 entries for context
            )

            // Create and save the entry
            let entry = SymptomEntry(
                bodyPart: bodyPart,
                painLevel: painLevel,
                llmAnalysis: analysis,
                userID: user.id
            )

            try await cloudKitService.saveSymptomEntry(entry)

            // Update UI
            symptomHistory.insert(entry, at: 0)
            selectedBodyPart = nil
            isAnalyzing = false

            // Trigger pattern analysis in background
            Task {
                await analyzePatterns()
            }

        } catch {
            errorMessage = error.localizedDescription
            isAnalyzing = false
        }
    }

    func deleteSymptomEntry(_ entry: SymptomEntry) async {
        guard currentUser != nil else { return }

        do {
            try await cloudKitService.deleteSymptomEntry(entry)
            symptomHistory.removeAll { $0.id == entry.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Pattern Analysis

    private func analyzePatterns() async {
        guard let user = currentUser, symptomHistory.count >= 3 else { return }

        do {
            let newPatterns = try await edgeFunctionService.generatePatternAnalysis(userID: user.id, entries: symptomHistory)

            // Save patterns to CloudKit
            for pattern in newPatterns {
                let analysis = PatternAnalysis(
                    userID: user.id,
                    pattern: pattern.pattern,
                    confidence: pattern.confidence,
                    timeframe: pattern.timeframe,
                    relatedBodyParts: pattern.relatedBodyParts
                )
                try await cloudKitService.savePatternAnalysis(analysis)
            }

            // Update UI
            self.patterns = newPatterns + self.patterns
            // Remove duplicates and keep newest
            self.patterns = self.patterns.sorted { $0.createdAt > $1.createdAt }

        } catch {
            print("Pattern analysis failed: \(error)")
            // Don't show error for pattern analysis as it's background
        }
    }

    // MARK: - Derived Properties

    var recentSymptoms: [SymptomEntry] {
        symptomHistory.filter { $0.timestamp > Date().addingTimeInterval(-7 * 24 * 3600) }
    }

    var mostProblematicAreas: [(bodyPart: String, count: Int)] {
        let bodyPartCounts = Dictionary(grouping: symptomHistory, by: { $0.bodyPart })
            .mapValues { $0.count }
            .sorted { $0.value > $1.value }
            .prefix(5)
            .map { (bodyPart: $0.key, count: $0.value) }

        return Array(bodyPartCounts)
    }

    var averagePainLevel: Double {
        guard !symptomHistory.isEmpty else { return 0 }
        let totalPain = symptomHistory.reduce(0) { $0 + $1.painLevel }
        return Double(totalPain) / Double(symptomHistory.count)
    }

    // MARK: - Setup

    private func setupSubscriptions() {
        // Note: Since services are protocols, they don't have objectWillChange publishers
        // This would be implemented with concrete service classes or Combine publishers
    }
}