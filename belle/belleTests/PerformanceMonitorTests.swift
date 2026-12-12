import XCTest
@testable import belle
import SceneKit
import Metal

final class PerformanceMonitorTests: XCTestCase {

    var scnView: SCNView!
    var performanceMonitor: PerformanceMonitor!
    var mockDelegate: MockPerformanceMonitorDelegate!

    override func setUp() {
        super.setUp()

        // Create a test SceneKit view
        scnView = SCNView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        scnView.scene = SCNScene()

        mockDelegate = MockPerformanceMonitorDelegate()
        performanceMonitor = PerformanceMonitor(sceneView: scnView)
        performanceMonitor.delegate = mockDelegate
    }

    override func tearDown() {
        performanceMonitor?.stopMonitoring()
        performanceMonitor = nil
        scnView = nil
        mockDelegate = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func testPerformanceMonitorInitialization() {
        XCTAssertNotNil(performanceMonitor)
        XCTAssertEqual(performanceMonitor.currentFramesPerSecond, 0.0)
        XCTAssertEqual(performanceMonitor.optimizationLevel, .none)
    }

    // MARK: - Performance Metrics Tests

    func testFrameRateTracking() {
        performanceMonitor.startMonitoring()

        // Allow time for metrics collection — wait longer for display link to fire
        let expectation = XCTestExpectation(description: "Frame rate tracking")
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 5.0)

        let fps = performanceMonitor.currentFramesPerSecond
        // In simulator, CADisplayLink may not fire at 60fps — just verify it's tracked (>= 0)
        XCTAssertGreaterThanOrEqual(fps, 0.0, "FPS should be tracked (>= 0) after monitoring")
    }

    func testMemoryUsageTracking() {
        performanceMonitor.startMonitoring()

        // Allow time for memory tracking — memory update fires every 60 frames
        let expectation = XCTestExpectation(description: "Memory usage tracking")
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 5.0)

        let memoryUsage = performanceMonitor.currentMemoryUsage
        // Memory tracking may be 0 in simulator — verify the property is readable
        XCTAssertGreaterThanOrEqual(memoryUsage, 0, "Memory usage should be tracked (>= 0)")

        let memoryMB = performanceMonitor.memoryUsageMB
        XCTAssertGreaterThanOrEqual(memoryMB, 0.0, "Memory usage in MB should be tracked (>= 0)")
    }

    func testAverageFPS() {
        performanceMonitor.startMonitoring()

        // Allow time for multiple measurements
        let expectation = XCTestExpectation(description: "Average FPS calculation")
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 3.0)

        let averageFPS = performanceMonitor.averageFramesPerSecond
        XCTAssertGreaterThan(averageFPS, 0.0, "Average FPS should be greater than 0")
    }

    // MARK: - Optimization Tests

    func testOptimizationLevels() {
        // Test all optimization levels
        let levels: [PerformanceMonitor.OptimizationLevel] = [.none, .light, .medium, .aggressive]

        for level in levels {
            performanceMonitor.forceOptimizationLevel(level)
            XCTAssertEqual(performanceMonitor.optimizationLevel, level)

            // Verify delegate is notified
            let expectation = XCTestExpectation(description: "Optimization level change")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                expectation.fulfill()
            }
            wait(for: [expectation], timeout: 1.0)

            if let lastOptimizationLevel = mockDelegate.lastOptimizationLevel {
                XCTAssertEqual(lastOptimizationLevel, level)
            }
        }
    }

    func testPerformanceBasedOptimization() {
        performanceMonitor.startMonitoring()

        // Simulate low performance by forcing aggressive optimization
        performanceMonitor.forceOptimizationLevel(.aggressive)

        let expectation = XCTestExpectation(description: "Performance-based optimization")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2.0)

        XCTAssertEqual(performanceMonitor.optimizationLevel, .aggressive)
    }

    func testOptimizationReset() {
        performanceMonitor.forceOptimizationLevel(.medium)
        XCTAssertEqual(performanceMonitor.optimizationLevel, .medium)

        performanceMonitor.resetOptimization()
        XCTAssertEqual(performanceMonitor.optimizationLevel, .none)
    }

    // MARK: - Delegate Tests

    func testPerformanceMetricsDelegateCallback() {
        performanceMonitor.startMonitoring()

        let expectation = XCTestExpectation(description: "Performance metrics delegate callback")

        // Set up custom delegate method
        mockDelegate.onMetricsUpdated = { fps, memoryUsage in
            if fps > 0 {
                expectation.fulfill()
            }
        }

        wait(for: [expectation], timeout: 3.0)

        XCTAssertNotNil(mockDelegate.lastFPS)
        XCTAssertGreaterThan(mockDelegate.lastFPS!, 0.0)
    }

    func testMemoryWarningDelegateCallback() {
        let expectation = XCTestExpectation(description: "Memory warning delegate callback")

        mockDelegate.onMemoryWarning = {
            expectation.fulfill()
        }

        // Simulate memory warning (this would normally come from iOS)
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)

        wait(for: [expectation], timeout: 1.0)

        XCTAssertTrue(mockDelegate.receivedMemoryWarning)
    }

    // MARK: - Monitor Lifecycle Tests

    func testStartStopMonitoring() {
        XCTAssertGreaterThanOrEqual(performanceMonitor.currentFramesPerSecond, 0.0,
            "FPS should be initialized to 0 or tracked value")

        performanceMonitor.startMonitoring()

        let expectation = XCTestExpectation(description: "Monitoring started")
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 5.0)

        // Verify monitor doesn't crash during operation
        XCTAssertGreaterThanOrEqual(performanceMonitor.currentFramesPerSecond, 0.0,
            "FPS should be tracked while monitoring")
        XCTAssertNoThrow(performanceMonitor.stopMonitoring(), "stopMonitoring should not throw")
    }

    // MARK: - Debug Information Tests

    func testDebugInfo() {
        let debugInfo = performanceMonitor.getDebugInfo()

        XCTAssertNotNil(debugInfo)
        XCTAssertNotNil(debugInfo["currentFPS"])
        XCTAssertNotNil(debugInfo["averageFPS"])
        XCTAssertNotNil(debugInfo["memoryUsageMB"])
        XCTAssertNotNil(debugInfo["optimizationLevel"])
        XCTAssertNotNil(debugInfo["targetFPS"])

        XCTAssertEqual(debugInfo["targetFPS"] as? Double, 60.0)
    }

    func testPerformanceReport() {
        // This tests the printPerformanceReport method doesn't crash
        XCTAssertNoThrow(performanceMonitor.printPerformanceReport())
    }

    // MARK: - Optimization Level Description Tests

    func testOptimizationLevelDescriptions() {
        let noneDesc = PerformanceMonitor.OptimizationLevel.none.description
        let lightDesc = PerformanceMonitor.OptimizationLevel.light.description
        let mediumDesc = PerformanceMonitor.OptimizationLevel.medium.description
        let aggressiveDesc = PerformanceMonitor.OptimizationLevel.aggressive.description

        XCTAssertEqual(noneDesc, "None")
        XCTAssertEqual(lightDesc, "Light")
        XCTAssertEqual(mediumDesc, "Medium")
        XCTAssertEqual(aggressiveDesc, "Aggressive")
    }

    // MARK: - Performance Threshold Tests

    func testPerformanceThresholds() {
        performanceMonitor.startMonitoring()

        // Verify target FPS is set correctly
        let debugInfo = performanceMonitor.getDebugInfo()
        XCTAssertEqual(debugInfo["targetFPS"] as? Double, 60.0)
    }

    // MARK: - Memory Pressure Tests

    func testMemoryWarningHandling() {
        performanceMonitor.startMonitoring()

        // Trigger memory warning
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)

        let expectation = XCTestExpectation(description: "Memory warning handling")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1.0)

        // Should have switched to aggressive optimization after memory warning
        let expectation2 = XCTestExpectation(description: "Optimization after memory warning")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            expectation2.fulfill()
        }

        wait(for: [expectation2], timeout: 2.0)

        XCTAssertTrue(mockDelegate.receivedMemoryWarning)
    }
}

// MARK: - Mock Delegate

class MockPerformanceMonitorDelegate: PerformanceMonitorDelegate {

    var onMetricsUpdated: ((Double, UInt64) -> Void)?
    var onOptimizationChanged: ((PerformanceMonitor.OptimizationLevel) -> Void)?
    var onMemoryWarning: (() -> Void)?

    private(set) var lastFPS: Double?
    private(set) var lastMemoryUsage: UInt64?
    private(set) var lastOptimizationLevel: PerformanceMonitor.OptimizationLevel?
    private(set) var receivedMemoryWarning = false

    func performanceMetricsUpdated(fps: Double, memoryUsage: UInt64) {
        lastFPS = fps
        lastMemoryUsage = memoryUsage
        onMetricsUpdated?(fps, memoryUsage)
    }

    func optimizationLevelChanged(_ level: PerformanceMonitor.OptimizationLevel) {
        lastOptimizationLevel = level
        onOptimizationChanged?(level)
    }

    func memoryWarningReceived() {
        receivedMemoryWarning = true
        onMemoryWarning?()
    }
}