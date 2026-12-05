import Foundation
import SceneKit
import UIKit

class PerformanceMonitor {

    // MARK: - Properties

    private weak var sceneView: SCNView?
    private var displayLink: CADisplayLink?
    private var frameCount = 0
    private var lastTimestamp: CFTimeInterval = 0

    // Performance metrics
    private var currentFPS: Double = 0
    private var frameTimeHistory: [Double] = []
    private var memoryUsage: UInt64 = 0
    private var isOptimizationEnabled = false

    // Performance thresholds
    private let targetFPS: Double = 60.0
    private let minimumAcceptableFPS: Double = 30.0
    private let memoryWarningThreshold: UInt64 = 100 * 1024 * 1024 // 100MB

    // Optimization levels
    enum OptimizationLevel {
        case none
        case light
        case medium
        case aggressive
    }

    private var currentOptimizationLevel: OptimizationLevel = .none

    // MARK: - Delegate

    weak var delegate: PerformanceMonitorDelegate?

    // MARK: - Initialization

    init(sceneView: SCNView) {
        self.sceneView = sceneView
        setupMonitoring()
        setupMemoryWarningObserver()
    }

    deinit {
        stopMonitoring()
    }

    // MARK: - Monitoring Setup

    private func setupMonitoring() {
        displayLink = CADisplayLink(target: self, selector: #selector(updatePerformanceMetrics))
        // Reduced from 30 to 10 FPS to decrease overhead
        displayLink?.preferredFramesPerSecond = 10
        displayLink?.add(to: .main, forMode: .default)
    }

    private func setupMemoryWarningObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleMemoryWarning),
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )
    }

    // MARK: - Performance Tracking

    @objc private func updatePerformanceMetrics() {
        guard let displayLink = displayLink else { return }

        let currentTime = displayLink.timestamp

        if lastTimestamp == 0 {
            lastTimestamp = currentTime
            return
        }

        frameCount += 1

        // Calculate FPS every second
        if currentTime - lastTimestamp >= 1.0 {
            currentFPS = Double(frameCount) / (currentTime - lastTimestamp)
            frameTimeHistory.append(1.0 / currentFPS)

            // Keep only last 60 frame times for moving average
            if frameTimeHistory.count > 60 {
                frameTimeHistory.removeFirst()
            }

            // Check if optimization is needed
            checkPerformanceAndOptimize()

            // Reset counters
            frameCount = 0
            lastTimestamp = currentTime

            // Notify delegate
            delegate?.performanceMetricsUpdated(fps: currentFPS, memoryUsage: memoryUsage)
        }

        // Update memory usage periodically - reduced from every 30 to every 60 frames
        if frameCount % 60 == 0 { // Every 60 frames (reduced overhead)
            updateMemoryUsage()
        }
    }

    private func updateMemoryUsage() {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4

        let kerr: kern_return_t = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_,
                         task_flavor_t(MACH_TASK_BASIC_INFO),
                         $0,
                         &count)
            }
        }

        if kerr == KERN_SUCCESS {
            memoryUsage = info.resident_size
        }
    }

    @objc private func handleMemoryWarning() {
        print("Memory warning received - applying aggressive optimization")
        setOptimizationLevel(.aggressive)
        delegate?.memoryWarningReceived()
    }

    // MARK: - Performance Optimization

    private func checkPerformanceAndOptimize() {
        guard !isOptimizationEnabled else { return }

        let averageFrameTime = frameTimeHistory.reduce(0, +) / Double(frameTimeHistory.count)
        let currentFPS = 1.0 / averageFrameTime

        if currentFPS < minimumAcceptableFPS {
            if currentOptimizationLevel == .none {
                setOptimizationLevel(.light)
            } else if currentOptimizationLevel == .light {
                setOptimizationLevel(.medium)
            } else if currentOptimizationLevel == .medium {
                setOptimizationLevel(.aggressive)
            }
        } else if currentFPS >= targetFPS * 0.9 && currentOptimizationLevel != .none {
            // Performance is good, reduce optimization
            if currentOptimizationLevel == .aggressive {
                setOptimizationLevel(.medium)
            } else if currentOptimizationLevel == .medium {
                setOptimizationLevel(.light)
            } else if currentOptimizationLevel == .light {
                setOptimizationLevel(.none)
            }
        }
    }

    private func setOptimizationLevel(_ level: OptimizationLevel) {
        guard currentOptimizationLevel != level else { return }

        currentOptimizationLevel = level
        print("Setting optimization level: \(level)")

        switch level {
        case .none:
            applyNoOptimization()
        case .light:
            applyLightOptimization()
        case .medium:
            applyMediumOptimization()
        case .aggressive:
            applyAggressiveOptimization()
        }

        delegate?.optimizationLevelChanged(level)
    }

    private func applyNoOptimization() {
        guard let sceneView = sceneView else { return }

        // Maximum quality settings
        sceneView.antialiasingMode = .multisampling4X
        sceneView.preferredFramesPerSecond = 60

        // Enable all features
        enableAllFeatures(sceneView)
    }

    private func applyLightOptimization() {
        guard let sceneView = sceneView else { return }

        // Slightly reduce quality
        sceneView.antialiasingMode = .multisampling2X
        sceneView.preferredFramesPerSecond = 60

        // Keep most features enabled
        enableMostFeatures(sceneView)
    }

    private func applyMediumOptimization() {
        guard let sceneView = sceneView else { return }

        // Moderate quality reduction
        sceneView.antialiasingMode = .none
        sceneView.preferredFramesPerSecond = 45

        // Disable some features
        enableEssentialFeatures(sceneView)
    }

    private func applyAggressiveOptimization() {
        guard let sceneView = sceneView else { return }

        // Maximum optimization
        sceneView.antialiasingMode = .none
        sceneView.preferredFramesPerSecond = 30

        // Disable non-essential features
        enableMinimalFeatures(sceneView)

        // Reduce texture quality
        reduceTextureQuality()
    }

    private func enableAllFeatures(_ sceneView: SCNView) {
        sceneView.autoenablesDefaultLighting = true
        sceneView.showsStatistics = false
        // Enable shadows, reflections, etc.
    }

    private func enableMostFeatures(_ sceneView: SCNView) {
        sceneView.autoenablesDefaultLighting = true
        sceneView.showsStatistics = false
        // Disable some expensive effects
    }

    private func enableEssentialFeatures(_ sceneView: SCNView) {
        sceneView.autoenablesDefaultLighting = false
        sceneView.showsStatistics = false
        // Only essential lighting
    }

    private func enableMinimalFeatures(_ sceneView: SCNView) {
        sceneView.autoenablesDefaultLighting = false
        sceneView.showsStatistics = false
        // Bare minimum rendering
    }

    private func reduceTextureQuality() {
        // Reduce texture resolution and compression
        // This would involve updating material properties
        print("Reducing texture quality for performance")
    }

    // MARK: - Public Interface

    func startMonitoring() {
        if displayLink == nil {
            setupMonitoring()
        }
        isOptimizationEnabled = true
    }

    func stopMonitoring() {
        displayLink?.invalidate()
        displayLink = nil
        isOptimizationEnabled = false
    }

    func forceOptimizationLevel(_ level: OptimizationLevel) {
        isOptimizationEnabled = true
        setOptimizationLevel(level)
    }

    func resetOptimization() {
        isOptimizationEnabled = false
        setOptimizationLevel(.none)
    }

    func pauseMonitoring() {
        displayLink?.isPaused = true
    }

    func resumeMonitoring() {
        displayLink?.isPaused = false
    }

    // MARK: - Performance Queries

    var currentFramesPerSecond: Double {
        return currentFPS
    }

    var averageFramesPerSecond: Double {
        guard !frameTimeHistory.isEmpty else { return 0 }
        let averageFrameTime = frameTimeHistory.reduce(0, +) / Double(frameTimeHistory.count)
        return 1.0 / averageFrameTime
    }

    var currentMemoryUsage: UInt64 {
        return memoryUsage
    }

    var memoryUsageMB: Double {
        return Double(memoryUsage) / (1024 * 1024)
    }

    var optimizationLevel: OptimizationLevel {
        return currentOptimizationLevel
    }

    // MARK: - Debug Information

    func getDebugInfo() -> [String: Any] {
        return [
            "currentFPS": currentFPS,
            "averageFPS": averageFramesPerSecond,
            "memoryUsageMB": memoryUsageMB,
            "optimizationLevel": "\(currentOptimizationLevel)",
            "frameTimeHistoryCount": frameTimeHistory.count,
            "targetFPS": targetFPS
        ]
    }

    func printPerformanceReport() {
        let info = getDebugInfo()
        print("=== Performance Report ===")
        for (key, value) in info {
            print("\(key): \(value)")
        }
        print("========================")
    }
}

// MARK: - Performance Monitor Delegate

protocol PerformanceMonitorDelegate: AnyObject {
    func performanceMetricsUpdated(fps: Double, memoryUsage: UInt64)
    func optimizationLevelChanged(_ level: PerformanceMonitor.OptimizationLevel)
    func memoryWarningReceived()
}

// MARK: - Extensions

extension PerformanceMonitor.OptimizationLevel: CustomStringConvertible {
    var description: String {
        switch self {
        case .none:
            return "None"
        case .light:
            return "Light"
        case .medium:
            return "Medium"
        case .aggressive:
            return "Aggressive"
        }
    }
}