import Foundation
import SceneKit
import UIKit
import Metal
import Network

enum BodyModelError: Error, LocalizedError {
    case modelFileNotFound(String)
    case modelLoadingFailed(String, underlying: Error)
    case sceneCreationFailed(String)
    case geometryCreationFailed(String)
    case materialCreationFailed(String)
    case memoryPressure
    case incompatibleDevice
    case networkUnavailable
    case downloadFailed(String)
    case invalidModelFormat(String)
    case textureLoadingFailed(String)
    case animationLoadingFailed(String)

    var errorDescription: String? {
        switch self {
        case .modelFileNotFound(let filename):
            return "3D model file '\(filename)' not found"
        case .modelLoadingFailed(let filename, let error):
            // Prevent recursive crash when error is BodyModelError itself
            if let bodyModelError = error as? BodyModelError {
                return "Failed to load 3D model '\(filename)': \(bodyModelError.errorDescription ?? "Unknown error")"
            }
            return "Failed to load 3D model '\(filename)': \(error.localizedDescription)"
        case .sceneCreationFailed(let details):
            return "Failed to create 3D scene: \(details)"
        case .geometryCreationFailed(let details):
            return "Failed to create 3D geometry: \(details)"
        case .materialCreationFailed(let details):
            return "Failed to create 3D material: \(details)"
        case .memoryPressure:
            return "Low memory - unable to load 3D model"
        case .incompatibleDevice:
            return "Device does not support required 3D features"
        case .networkUnavailable:
            return "Network connection required to download 3D model"
        case .downloadFailed(let details):
            return "Failed to download 3D model: \(details)"
        case .invalidModelFormat(let format):
            return "Unsupported 3D model format: \(format)"
        case .textureLoadingFailed(let textureName):
            return "Failed to load texture '\(textureName)'"
        case .animationLoadingFailed(let animationName):
            return "Failed to load animation '\(animationName)'"
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .modelFileNotFound:
            return "Please ensure the 3D model file is included in the app bundle"
        case .modelLoadingFailed:
            return "Try restarting the app or checking available storage"
        case .sceneCreationFailed:
            return "Try restarting the app or updating iOS"
        case .geometryCreationFailed:
            return "The app may need more memory to run properly"
        case .materialCreationFailed:
            return "Try restarting the app"
        case .memoryPressure:
            return "Close other apps to free up memory"
        case .incompatibleDevice:
            return "This feature requires a newer device"
        case .networkUnavailable:
            return "Check your internet connection and try again"
        case .downloadFailed:
            return "Check your internet connection and try again"
        case .invalidModelFormat:
            return "Please use a supported 3D model format (.usdz, .obj, .dae)"
        case .textureLoadingFailed:
            return "The texture file may be corrupted or missing"
        case .animationLoadingFailed:
            return "The animation file may be corrupted or incompatible"
        }
    }

    var severity: ErrorSeverity {
        switch self {
        case .modelFileNotFound, .sceneCreationFailed, .incompatibleDevice:
            return .critical
        case .modelLoadingFailed, .memoryPressure, .invalidModelFormat:
            return .high
        case .geometryCreationFailed, .materialCreationFailed, .networkUnavailable, .downloadFailed:
            return .medium
        case .textureLoadingFailed, .animationLoadingFailed:
            return .low
        }
    }
}

enum ErrorSeverity: String, CaseIterable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case critical = "Critical"

    var shouldRetry: Bool {
        switch self {
        case .low, .medium:
            return true
        case .high, .critical:
            return false
        }
    }

    var maxRetryAttempts: Int {
        switch self {
        case .low:
            return 5
        case .medium:
            return 3
        case .high:
            return 1
        case .critical:
            return 0
        }
    }

    var retryDelay: TimeInterval {
        switch self {
        case .low:
            return 1.0
        case .medium:
            return 2.0
        case .high:
            return 5.0
        case .critical:
            return 0
        }
    }
}

class BodyModelErrorManager {

    // MARK: - Properties

    private var retryAttempts: [String: Int] = [:]
    private var lastRetryTime: [String: Date] = [:]
    private let maxRetryHistory = 10

    // MARK: - Error Handling

    func handleError(_ error: Error, context: String = "") -> BodyModelError {
        let bodyModelError: BodyModelError

        if let existingError = error as? BodyModelError {
            // Don't wrap BodyModelError again - it's already in the correct format
            bodyModelError = existingError
            logError(bodyModelError, context: context)
            trackError(bodyModelError, context: context)
        } else {
            // Convert generic errors to BodyModelError
            bodyModelError = BodyModelError.modelLoadingFailed(context, underlying: error)
            logError(bodyModelError, context: context)
            trackError(bodyModelError, context: context)
        }

        return bodyModelError
    }

    func shouldRetry(_ error: BodyModelError, identifier: String) -> Bool {
        let severity = error.severity

        guard severity.shouldRetry else {
            return false
        }

        let currentAttempts = retryAttempts[identifier] ?? 0
        let maxAttempts = severity.maxRetryAttempts

        guard currentAttempts < maxAttempts else {
            return false
        }

        // Check exponential backoff
        if let lastRetry = lastRetryTime[identifier] {
            let timeSinceLastRetry = Date().timeIntervalSince(lastRetry)
            let requiredDelay = calculateBackoffDelay(attempt: currentAttempts, baseDelay: severity.retryDelay)

            return timeSinceLastRetry >= requiredDelay
        }

        return true
    }

    func recordRetryAttempt(for identifier: String) {
        retryAttempts[identifier] = (retryAttempts[identifier] ?? 0) + 1
        lastRetryTime[identifier] = Date()

        // Cleanup old retry history
        if retryAttempts.count > maxRetryHistory {
            let oldestIdentifier = retryAttempts.min { a, b in
                (lastRetryTime[a.key] ?? Date.distantPast) < (lastRetryTime[b.key] ?? Date.distantPast)
            }?.key

            if let oldest = oldestIdentifier {
                retryAttempts.removeValue(forKey: oldest)
                lastRetryTime.removeValue(forKey: oldest)
            }
        }
    }

    func resetRetryAttempts(for identifier: String) {
        retryAttempts.removeValue(forKey: identifier)
        lastRetryTime.removeValue(forKey: identifier)
    }

    // MARK: - Private Methods

    private func calculateBackoffDelay(attempt: Int, baseDelay: TimeInterval) -> TimeInterval {
        // Exponential backoff with jitter
        let exponentialDelay = baseDelay * pow(2.0, Double(attempt))
        let jitter = Double.random(in: 0.8...1.2) // Add 20% jitter
        return exponentialDelay * jitter
    }

    private func logError(_ error: BodyModelError, context: String) {
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let severity = error.severity.rawValue

        print("[\(timestamp)] [\(severity)] [3D Model Error] \(context): \(error.localizedDescription)")

        if let recovery = error.recoverySuggestion {
            print("[\(timestamp)] [\(severity)] [Recovery] \(recovery)")
        }
    }

    private func trackError(_ error: BodyModelError, context: String) {
        // In a real app, this would send to analytics service
        // For now, we'll just track in UserDefaults for debugging

        let errorData: [String: Any] = [
            "errorType": String(describing: type(of: error)),
            "severity": error.severity.rawValue,
            "context": context,
            "timestamp": Date().timeIntervalSince1970,
            "description": error.localizedDescription
        ]

        var errorHistory = UserDefaults.standard.array(forKey: "BodyModelErrorHistory") ?? []
        errorHistory.append(errorData)

        // Keep only last 50 errors
        if errorHistory.count > 50 {
            errorHistory = Array(errorHistory.suffix(50))
        }

        UserDefaults.standard.set(errorHistory, forKey: "BodyModelErrorHistory")
    }

    // MARK: - Public Interface

    func getErrorHistory() -> [[String: Any]] {
        return UserDefaults.standard.array(forKey: "BodyModelErrorHistory") as? [[String: Any]] ?? []
    }

    func clearErrorHistory() {
        UserDefaults.standard.removeObject(forKey: "BodyModelErrorHistory")
    }

    func getRetryInfo(for identifier: String) -> (attempts: Int, canRetry: Bool, nextRetryTime: Date?) {
        let attempts = retryAttempts[identifier] ?? 0

        if let lastRetry = lastRetryTime[identifier] {
            let error = BodyModelError.modelLoadingFailed("", underlying: NSError(domain: "BodyModelErrorManager", code: 1, userInfo: nil))
            let severity = error.severity
            let requiredDelay = calculateBackoffDelay(attempt: attempts, baseDelay: severity.retryDelay)
            let nextRetryTime = lastRetry.addingTimeInterval(requiredDelay)

            return (attempts: attempts, canRetry: Date() >= nextRetryTime, nextRetryTime: nextRetryTime)
        }

        return (attempts: attempts, canRetry: true, nextRetryTime: nil)
    }

    // MARK: - Device Compatibility

    func checkDeviceCompatibility() -> BodyModelError? {
        // Check for minimum iOS version
        if #available(iOS 13.0, *) {
            // SceneKit is available and stable
        } else {
            return .incompatibleDevice
        }

        // Check available memory
        let physicalMemory = ProcessInfo.processInfo.physicalMemory
        let requiredMemory = 500 * 1024 * 1024 // 500MB minimum

        if physicalMemory < requiredMemory {
            return .memoryPressure
        }

        // Check for 3D graphics support
        guard MTLCreateSystemDefaultDevice() != nil else {
            return .incompatibleDevice
        }

        return nil
    }

    // MARK: - Network Status

    func checkNetworkAvailability() -> BodyModelError? {
        let networkPath = Network.shared.path

        switch networkPath.status {
        case .satisfied:
            return nil
        case .unsatisfied:
            return .networkUnavailable
        case .requiresConnection:
            return .networkUnavailable
        @unknown default:
            return .networkUnavailable
        }
    }
}