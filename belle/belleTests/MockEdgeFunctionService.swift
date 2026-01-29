//
//  MockEdgeFunctionService.swift
//  belleTests
//
//  Created by Claude on 2026/01/29.
//

import Foundation
import Combine
@testable import belle

/// Mock implementation of EdgeFunctionService for testing
/// Provides deterministic responses without making network calls
class MockEdgeFunctionService: EdgeFunctionServiceProtocol, ObservableObject {

    var shouldSucceed = true
    var mockAnalysis = "Mock analysis: This is a test response from the LLM"
    var mockPatterns: [PatternAnalysis] = []
    var mockError: EdgeFunctionError?

    @Published var isLoading = false
    @Published var errorMessage: String?

    var baseURL: String {
        return "https://mock.example.com"
    }

    // MARK: - Analyze Symptom

    func analyzeSymptom(
        bodyPart: String,
        painLevel: Int,
        history: [SymptomEntry]
    ) async throws -> String {

        isLoading = true
        defer { isLoading = false }

        // Simulate network delay
        try await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds

        if shouldSucceed {
            return generateMockAnalysis(bodyPart: bodyPart, painLevel: painLevel)
        } else {
            throw mockError ?? EdgeFunctionError.serverError
        }
    }

    // MARK: - Generate Pattern Analysis

    func generatePatternAnalysis(
        userID: String,
        entries: [SymptomEntry]
    ) async throws -> [PatternAnalysis] {

        isLoading = true
        defer { isLoading = false }

        // Simulate network delay
        try await Task.sleep(nanoseconds: 200_000_000) // 0.2 seconds

        if shouldSucceed {
            if mockPatterns.isEmpty {
                return generateMockPatterns(userID: userID, entries: entries)
            } else {
                return mockPatterns
            }
        } else {
            throw mockError ?? EdgeFunctionError.serverError
        }
    }

    // MARK: - Mock Data Generators

    private func generateMockAnalysis(bodyPart: String, painLevel: Int) -> String {
        """
        Based on the reported pain level of \(painLevel)/10 in the \(bodyPart) area:

        **Possible Causes:**
        - Muscle strain or tension
        - Overuse or repetitive motion
        - Poor posture or ergonomics

        **Recommendations:**
        - Rest the affected area
        - Apply ice or heat therapy
        - Consider gentle stretching exercises
        - Monitor for changes over the next 24-48 hours

        **When to Seek Medical Attention:**
        - Pain persists beyond 1 week
        - Pain increases in intensity
        - Additional symptoms develop (fever, swelling, etc.)

        *This is not medical advice. Please consult a healthcare professional for proper diagnosis and treatment.*
        """
    }

    private func generateMockPatterns(userID: String, entries: [SymptomEntry]) -> [PatternAnalysis] {
        guard entries.count > 1 else {
            return []
        }

        // Analyze body part frequency
        let bodyPartCounts = Dictionary(grouping: entries, by: { $0.bodyPart })
            .mapValues { $0.count }
            .sorted { $0.value > $1.value }

        // Analyze average pain levels
        let avgPainLevel = Double(entries.reduce(0) { $0 + $1.painLevel }) / Double(entries.count)

        return [
            PatternAnalysis(
                userID: userID,
                pattern: "Most frequent symptoms occur in \(bodyPartCounts.first?.key ?? "unknown")",
                confidence: 0.85,
                timeframe: "last 30 days",
                relatedBodyParts: Array(bodyPartCounts.prefix(3).map { $0.key })
            ),
            PatternAnalysis(
                userID: userID,
                pattern: "Average pain intensity: \(String(format: "%.1f", avgPainLevel))/10",
                confidence: 0.90,
                timeframe: "all entries",
                relatedBodyParts: []
            )
        ]
    }
}
