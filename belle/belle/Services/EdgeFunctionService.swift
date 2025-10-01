import Foundation
import Combine

protocol EdgeFunctionServiceProtocol {
    func analyzeSymptom(bodyPart: String, painLevel: Int, history: [SymptomEntry]) async throws -> String
    func generatePatternAnalysis(userID: String, entries: [SymptomEntry]) async throws -> [PatternAnalysis]
}

class EdgeFunctionService: EdgeFunctionServiceProtocol, ObservableObject {
    private let baseURL: URL
    private let session = URLSession.shared

    @Published var isLoading = false
    @Published var errorMessage: String?

    init(baseURL: String = "https://bodyhealthtracker.vercel.app") {
        self.baseURL = URL(string: baseURL)!
    }

    // MARK: - Symptom Analysis

    func analyzeSymptom(bodyPart: String, painLevel: Int, history: [SymptomEntry]) async throws -> String {
        isLoading = true
        defer { isLoading = false }

        let endpoint = baseURL.appending(path: "/api/analyze-symptom")

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30.0

        let requestBody = SymptomAnalysisRequest(
            bodyPart: bodyPart,
            painLevel: painLevel,
            history: history.map { entry in
                SymptomHistoryEntry(
                    bodyPart: entry.bodyPart,
                    painLevel: entry.painLevel,
                    timestamp: entry.timestamp
                )
            }
        )

        do {
            request.httpBody = try JSONEncoder().encode(requestBody)
        } catch {
            throw EdgeFunctionError.invalidRequest
        }

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw EdgeFunctionError.invalidResponse
            }

            switch httpResponse.statusCode {
            case 200...299:
                let analysisResponse = try JSONDecoder().decode(AnalysisResponse.self, from: data)
                return analysisResponse.analysis
            case 400:
                throw EdgeFunctionError.badRequest
            case 429:
                throw EdgeFunctionError.rateLimitExceeded
            case 500...599:
                throw EdgeFunctionError.serverError
            default:
                throw EdgeFunctionError.unknownError
            }
        } catch let error as EdgeFunctionError {
            throw error
        } catch {
            throw EdgeFunctionError.networkError(error)
        }
    }

    func generatePatternAnalysis(userID: String, entries: [SymptomEntry]) async throws -> [PatternAnalysis] {
        isLoading = true
        defer { isLoading = false }

        let endpoint = baseURL.appending(path: "/api/generate-patterns")

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60.0 // Longer timeout for pattern analysis

        let requestBody = PatternAnalysisRequest(
            entries: entries.map { entry in
                SymptomHistoryEntry(
                    bodyPart: entry.bodyPart,
                    painLevel: entry.painLevel,
                    timestamp: entry.timestamp
                )
            }
        )

        do {
            request.httpBody = try JSONEncoder().encode(requestBody)
        } catch {
            throw EdgeFunctionError.invalidRequest
        }

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw EdgeFunctionError.invalidResponse
            }

            switch httpResponse.statusCode {
            case 200...299:
                let patternResponse = try JSONDecoder().decode(PatternAnalysisResponse.self, from: data)
                return patternResponse.patterns.map { data in
                    PatternAnalysis(
                        userID: userID,
                        pattern: data.pattern,
                        confidence: data.confidence,
                        timeframe: data.timeframe,
                        relatedBodyParts: data.relatedBodyParts
                    )
                }
            case 400:
                throw EdgeFunctionError.badRequest
            case 429:
                throw EdgeFunctionError.rateLimitExceeded
            case 500...599:
                throw EdgeFunctionError.serverError
            default:
                throw EdgeFunctionError.unknownError
            }
        } catch let error as EdgeFunctionError {
            throw error
        } catch {
            throw EdgeFunctionError.networkError(error)
        }
    }
}

// MARK: - Request/Response Models

struct SymptomAnalysisRequest: Codable {
    let bodyPart: String
    let painLevel: Int
    let history: [SymptomHistoryEntry]
}

struct SymptomHistoryEntry: Codable {
    let bodyPart: String
    let painLevel: Int
    let timestamp: Date
}

struct AnalysisResponse: Codable {
    let analysis: String
    let confidence: Double
    let timestamp: Date
}

struct PatternAnalysisRequest: Codable {
    let entries: [SymptomHistoryEntry]
}

struct PatternAnalysisResponse: Codable {
    let patterns: [PatternAnalysisData]
}

struct PatternAnalysisData: Codable {
    let pattern: String
    let confidence: Double
    let timeframe: String
    let relatedBodyParts: [String]
}

// MARK: - Error Types

enum EdgeFunctionError: LocalizedError {
    case invalidRequest
    case invalidResponse
    case badRequest
    case rateLimitExceeded
    case serverError
    case unknownError
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidRequest:
            return "Invalid request format"
        case .invalidResponse:
            return "Invalid response from server"
        case .badRequest:
            return "Invalid request parameters"
        case .rateLimitExceeded:
            return "Too many requests. Please try again later."
        case .serverError:
            return "Server error. Please try again later."
        case .unknownError:
            return "An unknown error occurred"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .networkError:
            return "Please check your internet connection and try again."
        case .rateLimitExceeded:
            return "Please wait a few minutes before trying again."
        case .serverError:
            return "The service is temporarily unavailable. Please try again later."
        default:
            return "Please try again or contact support if the problem persists."
        }
    }
}