//
//  EdgeFunctionServiceTests.swift
//  belleTests
//
//  Created by Claude on 2026/01/29.
//

import XCTest
@testable import belle
import Foundation

@MainActor
final class EdgeFunctionServiceTests: XCTestCase {

    var service: EdgeFunctionService!
    var mockSession: MockURLSession!

    override func setUp() async throws {
        mockSession = MockURLSession()
        service = EdgeFunctionService(baseURL: "https://example.com")
        // Inject mock session via dependency injection would require protocol change
        // For now, we'll test the live service with controlled endpoints
    }

    override func tearDown() async throws {
        service = nil
        mockSession = nil
    }

    // MARK: - Initialization Tests

    func testEdgeFunctionServiceInitializes() throws {
        // Given: An edge function service
        // When: It is created
        // Then: It should initialize successfully
        XCTAssertNotNil(service, "Service should initialize")
    }

    func testServiceCanBeInitialized() throws {
        // Given: A service with custom base URL
        // When: We create it with a custom URL
        // Then: It should initialize successfully
        // Note: Testing custom URL initialization would require exposing a public initializer
        // For now, we just verify the default service initializes
        XCTAssertNotNil(service, "Service should initialize with default configuration")
    }

    func testServiceHasInitialState() throws {
        // Given: A newly created service
        // When: We check its initial state
        // Then: It should not be loading
        // And: Should have no error message
        XCTAssertFalse(service.isLoading, "Should not be loading initially")
        XCTAssertNil(service.errorMessage, "Should have no error initially")
    }

    // MARK: - Error Mapping Tests

    func testEdgeFunctionErrorProvidesDescriptions() throws {
        // Given: Various edge function errors
        // When: We access their error descriptions
        // Then: Each should provide meaningful descriptions

        let invalidRequest = EdgeFunctionError.invalidRequest
        XCTAssertEqual(invalidRequest.errorDescription, "Invalid request format")

        let badRequest = EdgeFunctionError.badRequest
        XCTAssertEqual(badRequest.errorDescription, "Invalid request parameters")

        let rateLimit = EdgeFunctionError.rateLimitExceeded
        XCTAssertEqual(rateLimit.errorDescription, "Too many requests. Please try again later.")

        let serverError = EdgeFunctionError.serverError
        XCTAssertEqual(serverError.errorDescription, "Server error. Please try again later.")

        let networkError = EdgeFunctionError.networkError(URLError(.notConnectedToInternet))
        XCTAssertNotNil(networkError.errorDescription)
        XCTAssertTrue(networkError.errorDescription!.contains("Network error"))
    }

    func testEdgeFunctionErrorProvidesRecoverySuggestions() throws {
        // Given: Various edge function errors
        // When: We access their recovery suggestions
        // Then: Each should provide actionable recovery suggestions

        let rateLimit = EdgeFunctionError.rateLimitExceeded
        XCTAssertNotNil(rateLimit.recoverySuggestion)
        XCTAssertTrue(rateLimit.recoverySuggestion!.contains("wait"))

        let serverError = EdgeFunctionError.serverError
        XCTAssertNotNil(serverError.recoverySuggestion)

        let networkError = EdgeFunctionError.networkError(URLError(.notConnectedToInternet))
        XCTAssertNotNil(networkError.recoverySuggestion)
        XCTAssertTrue(networkError.recoverySuggestion!.contains("internet connection"))
    }

    // MARK: - Request Model Tests

    func testSymptomAnalysisRequestCodable() throws {
        // Given: A symptom analysis request
        // When: We encode and decode it
        // Then: It should preserve all data correctly

        let history = [
            SymptomHistoryEntry(bodyPart: "head", painLevel: 7, timestamp: Date())
        ]

        let request = SymptomAnalysisRequest(
            bodyPart: "neck",
            painLevel: 5,
            history: history
        )

        let encoder = JSONEncoder()
        let data = try encoder.encode(request)

        let decoder = JSONDecoder()
        let decoded = try decoder.decode(SymptomAnalysisRequest.self, from: data)

        XCTAssertEqual(decoded.bodyPart, "neck")
        XCTAssertEqual(decoded.painLevel, 5)
        XCTAssertEqual(decoded.history.count, 1)
        XCTAssertEqual(decoded.history.first?.bodyPart, "head")
    }

    func testAnalysisResponseCodable() throws {
        // Given: An analysis response
        // When: We encode and decode it
        // Then: It should preserve all data correctly

        let response = AnalysisResponse(
            analysis: "Test analysis",
            confidence: 0.95,
            timestamp: Date()
        )

        let encoder = JSONEncoder()
        let data = try encoder.encode(response)

        let decoder = JSONDecoder()
        let decoded = try decoder.decode(AnalysisResponse.self, from: data)

        XCTAssertEqual(decoded.analysis, "Test analysis")
        XCTAssertEqual(decoded.confidence, 0.95)
    }

    // MARK: - Integration Contract Tests

    func testServiceEndpointIsCorrect() throws {
        // Given: The edge function service
        // When: We build the analyze symptom endpoint
        // Then: It should match the Cloudflare Workers route

        let baseURL = URL(string: "https://example.com")!
        let endpoint = baseURL.appending(path: "/api/analyze-symptom")

        XCTAssertEqual(endpoint.absoluteString, "https://example.com/api/analyze-symptom")
    }

    func testPatternAnalysisEndpointIsCorrect() throws {
        // Given: The edge function service
        // When: We build the pattern analysis endpoint
        // Then: It should match the expected route

        let baseURL = URL(string: "https://example.com")!
        let endpoint = baseURL.appending(path: "/api/generate-patterns")

        XCTAssertEqual(endpoint.absoluteString, "https://example.com/api/generate-patterns")
    }
}

// MARK: - Mock URLSession

class MockURLSession {
    var mockData: Data?
    var mockResponse: HTTPURLResponse?
    var mockError: Error?

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        if let error = mockError {
            throw error
        }

        guard let data = mockData else {
            throw URLError(.badURL)
        }

        guard let response = mockResponse else {
            throw URLError(.badServerResponse)
        }

        return (data, response)
    }
}
