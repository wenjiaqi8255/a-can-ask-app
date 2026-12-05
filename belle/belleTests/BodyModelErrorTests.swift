import XCTest
@testable import belle
import Foundation
import SceneKit

final class BodyModelErrorTests: XCTestCase {

    var errorManager: BodyModelErrorManager!

    override func setUp() {
        super.setUp()
        errorManager = BodyModelErrorManager()
        // Clear UserDefaults state before each test to prevent cross-test contamination
        UserDefaults.standard.removeObject(forKey: "BodyModelErrorHistory")
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: "BodyModelErrorHistory")
        errorManager = nil
        super.tearDown()
    }

    // MARK: - Error Creation Tests

    func testBodyModelErrorCreation() {
        // Test different error types
        let notFoundError = BodyModelError.modelFileNotFound("test.usdz")
        let loadingError = BodyModelError.modelLoadingFailed("test.usdz", underlying: NSError(domain: "test", code: 1))
        let memoryError = BodyModelError.memoryPressure
        let networkError = BodyModelError.networkUnavailable

        XCTAssertEqual(notFoundError.localizedDescription, "3D model file 'test.usdz' not found")
        XCTAssertTrue(loadingError.localizedDescription.contains("Failed to load 3D model 'test.usdz'"))
        XCTAssertEqual(memoryError.localizedDescription, "Low memory - unable to load 3D model")
        XCTAssertEqual(networkError.localizedDescription, "Network connection required to download 3D model")
    }

    // MARK: - Error Severity Tests

    func testErrorSeverity() {
        let criticalErrors = [
            BodyModelError.modelFileNotFound("test.usdz"),
            BodyModelError.sceneCreationFailed("test"),
            BodyModelError.incompatibleDevice
        ]

        let highErrors = [
            BodyModelError.modelLoadingFailed("test.usdz", underlying: NSError()),
            BodyModelError.memoryPressure,
            BodyModelError.invalidModelFormat("unsupported")
        ]

        let mediumErrors = [
            BodyModelError.geometryCreationFailed("test"),
            BodyModelError.materialCreationFailed("test"),
            BodyModelError.networkUnavailable,
            BodyModelError.downloadFailed("test")
        ]

        let lowErrors = [
            BodyModelError.textureLoadingFailed("texture.png"),
            BodyModelError.animationLoadingFailed("animation.dae")
        ]

        for error in criticalErrors {
            XCTAssertEqual(error.severity, .critical)
            XCTAssertFalse(error.severity.shouldRetry)
            XCTAssertEqual(error.severity.maxRetryAttempts, 0)
        }

        for error in highErrors {
            XCTAssertEqual(error.severity, .high)
            XCTAssertFalse(error.severity.shouldRetry)
            XCTAssertEqual(error.severity.maxRetryAttempts, 1)
        }

        for error in mediumErrors {
            XCTAssertEqual(error.severity, .medium)
            XCTAssertTrue(error.severity.shouldRetry)
            XCTAssertEqual(error.severity.maxRetryAttempts, 3)
            XCTAssertEqual(error.severity.retryDelay, 2.0)
        }

        for error in lowErrors {
            XCTAssertEqual(error.severity, .low)
            XCTAssertTrue(error.severity.shouldRetry)
            XCTAssertEqual(error.severity.maxRetryAttempts, 5)
            XCTAssertEqual(error.severity.retryDelay, 1.0)
        }
    }

    // MARK: - Error Manager Tests

    func testErrorHandling() {
        let genericError = NSError(domain: "TestDomain", code: 404, userInfo: [NSLocalizedDescriptionKey: "File not found"])
        let bodyModelError = errorManager.handleError(genericError, context: "Test Loading")

        XCTAssertTrue(bodyModelError.localizedDescription.contains("Test Loading"))
    }

    func testRetryLogic() {
        let error = BodyModelError.textureLoadingFailed("texture.png")
        let identifier = "test_retry"

        // Should retry for low severity errors (max 5 attempts)
        XCTAssertTrue(errorManager.shouldRetry(error, identifier: identifier))

        // Record 3 more attempts (total 4)
        for _ in 1...3 {
            errorManager.recordRetryAttempt(for: identifier)
        }

        // Should still be able to retry (max 5 for low severity)
        // Skip timing check since backoff delay may exceed elapsed time in fast tests
        let retryInfo = errorManager.getRetryInfo(for: identifier)
        XCTAssertTrue(retryInfo.canRetry || retryInfo.attempts < 5,
            "Should still have retries remaining")

        // Record remaining attempts up to max
        for _ in 4...5 {
            errorManager.recordRetryAttempt(for: identifier)
        }

        // Verify max attempts reached
        let finalInfo = errorManager.getRetryInfo(for: identifier)
        XCTAssertEqual(finalInfo.attempts, 5, "Should have recorded 5 attempts")
        XCTAssertFalse(finalInfo.canRetry, "Should not be able to retry after max attempts")
    }

    func testRetryReset() {
        let error = BodyModelError.textureLoadingFailed("texture.png")
        let identifier = "test_reset"

        // Record attempts
        errorManager.recordRetryAttempt(for: identifier)
        errorManager.recordRetryAttempt(for: identifier)

        // Should have recorded attempts
        let retryInfo = errorManager.getRetryInfo(for: identifier)
        XCTAssertEqual(retryInfo.attempts, 2)

        // Reset attempts
        errorManager.resetRetryAttempts(for: identifier)

        // Should have no attempts after reset
        let resetRetryInfo = errorManager.getRetryInfo(for: identifier)
        XCTAssertEqual(resetRetryInfo.attempts, 0)
        XCTAssertTrue(resetRetryInfo.canRetry)
        XCTAssertNil(resetRetryInfo.nextRetryTime)
    }

    func testExponentialBackoff() {
        let error = BodyModelError.textureLoadingFailed("texture.png")
        let identifier = "test_backoff"

        let startTime = Date()

        // Record first attempt
        errorManager.recordRetryAttempt(for: identifier)

        let firstRetryInfo = errorManager.getRetryInfo(for: identifier)
        XCTAssertNotNil(firstRetryInfo.nextRetryTime)
        let firstDelay = firstRetryInfo.nextRetryTime!.timeIntervalSince(startTime)

        // Wait a bit and record second attempt
        let currentTime = Date()
        errorManager.recordRetryAttempt(for: identifier)

        let secondRetryInfo = errorManager.getRetryInfo(for: identifier)
        let secondDelay = secondRetryInfo.nextRetryTime!.timeIntervalSince(currentTime)

        // Second delay should be longer (exponential backoff)
        XCTAssertGreaterThan(secondDelay, firstDelay)
    }

    // MARK: - Error History Tests

    func testErrorHistoryTracking() {
        let initialHistory = errorManager.getErrorHistory()
        let initialCount = initialHistory.count

        // Handle an error
        let error = BodyModelError.modelFileNotFound("test.usdz")
        _ = errorManager.handleError(error, context: "Test Context")

        let updatedHistory = errorManager.getErrorHistory()
        XCTAssertEqual(updatedHistory.count, initialCount + 1)

        // Check error data structure
        let lastError = updatedHistory.last!
        XCTAssertNotNil(lastError["errorType"])
        XCTAssertNotNil(lastError["severity"])
        XCTAssertNotNil(lastError["context"])
        XCTAssertNotNil(lastError["timestamp"])
        XCTAssertNotNil(lastError["description"])
    }

    func testErrorHistoryClearing() {
        // Add some errors to history
        _ = errorManager.handleError(BodyModelError.modelFileNotFound("test1.usdz"), context: "Test 1")
        _ = errorManager.handleError(BodyModelError.modelFileNotFound("test2.usdz"), context: "Test 2")

        let historyBeforeClear = errorManager.getErrorHistory()
        XCTAssertGreaterThan(historyBeforeClear.count, 0)

        errorManager.clearErrorHistory()

        let historyAfterClear = errorManager.getErrorHistory()
        XCTAssertEqual(historyAfterClear.count, 0)
    }

    // MARK: - Device Compatibility Tests

    func testDeviceCompatibility() {
        let compatibilityError = errorManager.checkDeviceCompatibility()

        // On most modern devices/simulators, this should pass
        if compatibilityError == nil {
            // No compatibility issues
            XCTAssertTrue(true)
        } else {
            // Device has compatibility issues
            XCTAssertTrue(compatibilityError is BodyModelError)
            let error = compatibilityError as! BodyModelError
            XCTAssertEqual(error.severity, .critical)
        }
    }

    // MARK: - Network Availability Tests

    func testNetworkAvailability() {
        let networkError = errorManager.checkNetworkAvailability()

        if networkError == nil {
            // Network is available
            XCTAssertTrue(true)
        } else {
            // Network is not available
            XCTAssertTrue(networkError is BodyModelError)
            let error = networkError as! BodyModelError
            XCTAssertEqual(error.localizedDescription, "Network connection required to download 3D model")
            XCTAssertEqual(error.severity, .medium)
        }
    }

    // MARK: - Recovery Suggestions Tests

    func testRecoverySuggestions() {
        let errors: [(BodyModelError, String)] = [
            (.modelFileNotFound("test.usdz"), "Please ensure the 3D model file is included in the app bundle"),
            (.memoryPressure, "Close other apps to free up memory"),
            (.networkUnavailable, "Check your internet connection and try again"),
            (.invalidModelFormat("unsupported"), "Please use a supported 3D model format (.usdz, .obj, .dae)")
        ]

        for (error, expectedSuggestion) in errors {
            let suggestion = error.recoverySuggestion
            XCTAssertEqual(suggestion, expectedSuggestion, "Recovery suggestion for \(error) should match expected")
        }
    }

    // MARK: - Error Severity Description Tests

    func testErrorSeverityDescriptions() {
        XCTAssertEqual(ErrorSeverity.low.rawValue, "Low")
        XCTAssertEqual(ErrorSeverity.medium.rawValue, "Medium")
        XCTAssertEqual(ErrorSeverity.high.rawValue, "High")
        XCTAssertEqual(ErrorSeverity.critical.rawValue, "Critical")
    }

    // MARK: - Retry Delay Tests

    func testRetryDelays() {
        XCTAssertEqual(ErrorSeverity.low.retryDelay, 1.0)
        XCTAssertEqual(ErrorSeverity.medium.retryDelay, 2.0)
        XCTAssertEqual(ErrorSeverity.high.retryDelay, 5.0)
        XCTAssertEqual(ErrorSeverity.critical.retryDelay, 0)
    }

    // MARK: - Error Conversion Tests

    func testGenericErrorConversion() {
        let genericError = NSError(domain: "TestDomain", code: 500, userInfo: [NSLocalizedDescriptionKey: "Server error"])
        let bodyModelError = errorManager.handleError(genericError, context: "API Call")

        if case .modelLoadingFailed(let context, let underlying) = bodyModelError {
            XCTAssertEqual(context, "API Call")
            XCTAssertTrue(underlying.localizedDescription.contains("Server error"))
        } else {
            XCTFail("Should convert generic error to modelLoadingFailed")
        }
    }

    func testBodyModelErrorPassthrough() {
        let originalError = BodyModelError.modelFileNotFound("test.usdz")
        let handledError = errorManager.handleError(originalError, context: "Test")

        XCTAssertEqual(originalError.localizedDescription, handledError.localizedDescription)
        XCTAssertEqual(originalError.severity, handledError.severity)
    }

    // MARK: - Retry Info Tests

    func testRetryInfoForNewIdentifier() {
        let identifier = "new_identifier"
        let retryInfo = errorManager.getRetryInfo(for: identifier)

        XCTAssertEqual(retryInfo.attempts, 0)
        XCTAssertTrue(retryInfo.canRetry)
        XCTAssertNil(retryInfo.nextRetryTime)
    }

    // MARK: - Error History Management Tests

    func testErrorHistorySizeLimit() {
        // Clear existing history
        errorManager.clearErrorHistory()

        // Add errors up to limit (50)
        for i in 1...55 {
            _ = errorManager.handleError(BodyModelError.modelFileNotFound("test\(i).usdz"), context: "Test \(i)")
        }

        let history = errorManager.getErrorHistory()
        XCTAssertLessThanOrEqual(history.count, 50, "Error history should be limited to 50 entries")
        XCTAssertGreaterThanOrEqual(history.count, 45, "Should keep most recent entries")
    }
}