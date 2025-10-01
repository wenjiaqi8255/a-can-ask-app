//
//  belleTests.swift
//  belleTests
//
//  Created by 温嘉琪 on 2025/10/1.
//

import XCTest
@testable import belle

final class belleTests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    // MARK: - SymptomEntry Tests

    func testSymptomEntryInitialization() throws {
        let entry = SymptomEntry(
            bodyPart: "head",
            painLevel: 7,
            llmAnalysis: "Test analysis",
            userID: "test-user"
        )

        XCTAssertEqual(entry.bodyPart, "head")
        XCTAssertEqual(entry.painLevel, 7)
        XCTAssertEqual(entry.llmAnalysis, "Test analysis")
        XCTAssertEqual(entry.userID, "test-user")
        XCTAssertTrue(entry.isValidPainLevel)
        XCTAssertEqual(entry.painSeverity, "Severe")
    }

    func testSymptomEntryPainValidation() throws {
        let validEntry = SymptomEntry(bodyPart: "head", painLevel: 5, llmAnalysis: "Test", userID: "test")
        XCTAssertTrue(validEntry.isValidPainLevel)

        let invalidEntryLow = SymptomEntry(bodyPart: "head", painLevel: 0, llmAnalysis: "Test", userID: "test")
        XCTAssertFalse(invalidEntryLow.isValidPainLevel)

        let invalidEntryHigh = SymptomEntry(bodyPart: "head", painLevel: 11, llmAnalysis: "Test", userID: "test")
        XCTAssertFalse(invalidEntryHigh.isValidPainLevel)
    }

    func testPainSeverityLevels() throws {
        let mildEntry = SymptomEntry(bodyPart: "head", painLevel: 2, llmAnalysis: "Test", userID: "test")
        XCTAssertEqual(mildEntry.painSeverity, "Mild")

        let moderateEntry = SymptomEntry(bodyPart: "head", painLevel: 5, llmAnalysis: "Test", userID: "test")
        XCTAssertEqual(moderateEntry.painSeverity, "Moderate")

        let severeEntry = SymptomEntry(bodyPart: "head", painLevel: 8, llmAnalysis: "Test", userID: "test")
        XCTAssertEqual(severeEntry.painSeverity, "Severe")

        let verySevereEntry = SymptomEntry(bodyPart: "head", painLevel: 10, llmAnalysis: "Test", userID: "test")
        XCTAssertEqual(verySevereEntry.painSeverity, "Very Severe")
    }

    // MARK: - User Tests

    func testUserInitialization() throws {
        let user = User(id: "test-user-123", preferredLanguage: "en", notificationsEnabled: false)

        XCTAssertEqual(user.id, "test-user-123")
        XCTAssertEqual(user.preferredLanguage, "en")
        XCTAssertFalse(user.notificationsEnabled)
        XCTAssertNotNil(user.createdAt)
    }

    func testUserDefaultValues() throws {
        let user = User(id: "test-user")

        XCTAssertEqual(user.preferredLanguage, "en")
        XCTAssertTrue(user.notificationsEnabled)
    }

    // MARK: - PatternAnalysis Tests

    func testPatternAnalysisInitialization() throws {
        let analysis = PatternAnalysis(
            userID: "test-user",
            pattern: "Test pattern",
            confidence: 0.85,
            timeframe: "Past week",
            relatedBodyParts: ["head", "neck"]
        )

        XCTAssertEqual(analysis.userID, "test-user")
        XCTAssertEqual(analysis.pattern, "Test pattern")
        XCTAssertEqual(analysis.confidence, 0.85, accuracy: 0.001)
        XCTAssertEqual(analysis.timeframe, "Past week")
        XCTAssertEqual(analysis.relatedBodyParts, ["head", "neck"])
        XCTAssertEqual(analysis.confidenceLevel, "High")
    }

    func testConfidenceLevels() throws {
        let lowConfidence = PatternAnalysis(userID: "test", pattern: "Test", confidence: 0.2, timeframe: "Test", relatedBodyParts: [])
        XCTAssertEqual(lowConfidence.confidenceLevel, "Low")

        let mediumConfidence = PatternAnalysis(userID: "test", pattern: "Test", confidence: 0.5, timeframe: "Test", relatedBodyParts: [])
        XCTAssertEqual(mediumConfidence.confidenceLevel, "Medium")

        let highConfidence = PatternAnalysis(userID: "test", pattern: "Test", confidence: 0.8, timeframe: "Test", relatedBodyParts: [])
        XCTAssertEqual(highConfidence.confidenceLevel, "High")

        let veryHighConfidence = PatternAnalysis(userID: "test", pattern: "Test", confidence: 0.95, timeframe: "Test", relatedBodyParts: [])
        XCTAssertEqual(veryHighConfidence.confidenceLevel, "Very High")
    }

    func testPerformanceExample() throws {
        // This is an example of a performance test case.
        self.measure {
            // Put the code you want to measure the time of here.
            for _ in 0..<1000 {
                _ = SymptomEntry(bodyPart: "head", painLevel: 5, llmAnalysis: "Test", userID: "test")
            }
        }
    }

}
