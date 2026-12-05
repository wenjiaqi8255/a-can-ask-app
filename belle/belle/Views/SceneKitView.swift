import SwiftUI
import SceneKit
import UIKit
import Combine

struct SceneKitView: UIViewRepresentable {

    @Binding var selectedBodyPart: String?
    @Binding var isLoading: Bool
    @Binding var errorMessage: String?

    let onBodyPartSelected: (String) -> Void

    @StateObject private var modelLoader = Body3DModelLoader()
    @State private var hasLoadedModel = false  // Prevent reloads

    func makeUIView(context: Context) -> SCNView {
        // Create SceneKit cache directory to prevent "fopen failed" errors
        createSceneKitCacheDirectory()

        let scnView = SCNView()
        scnView.scene = SCNScene()

        // Configure the scene view
        scnView.backgroundColor = UIColor.clear
        scnView.allowsCameraControl = true
        scnView.autoenablesDefaultLighting = true
        scnView.defaultCameraController.interactionMode = .orbitTurntable

        // Disable antialiasing for better performance (was .multisampling4X)
        scnView.antialiasingMode = .none

        // Force target FPS for better performance
        scnView.preferredFramesPerSecond = 60

        // Show FPS and statistics for testing (hidden in demo screenshots)
        #if DEBUG
        scnView.showsStatistics = !DemoModeConfig.isActive
        #endif

        // Set up the camera
        setupCamera(scnView)

        // Set up lighting
        setupLighting(scnView)

        // Set up performance monitoring
        setupPerformanceMonitoring(scnView, context: context)

        // Set up gesture recognizers
        setupGestureRecognizers(scnView, context: context)

        // Only load if not already loaded (prevents SwiftUI view recreation from reloading)
        if !hasLoadedModel {
            loadBodyModelAsync(scnView, context: context)
            hasLoadedModel = true
        }

        return scnView
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        // Update the view based on state changes
        if let errorMessage = errorMessage {
            showError(uiView, message: errorMessage)
        }
    }

    private func setupCamera(_ scnView: SCNView) {
        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.position = SCNVector3(x: 0, y: 0, z: 2.5)
        scnView.scene?.rootNode.addChildNode(cameraNode)

        // Configure camera properties
        cameraNode.camera?.fieldOfView = 60.0
        cameraNode.camera?.zNear = 0.1
        cameraNode.camera?.zFar = 100.0
    }

    private func setupLighting(_ scnView: SCNView) {
        // Disable default lighting to use custom setup
        scnView.autoenablesDefaultLighting = false

        // Use ONLY ambient light for fastest rendering (no directional calculations)
        let ambientLight = SCNNode()
        ambientLight.light = SCNLight()
        ambientLight.light!.type = .ambient
        ambientLight.light!.color = UIColor(white: 0.7, alpha: 1.0)  // Brighter since only ambient
        scnView.scene?.rootNode.addChildNode(ambientLight)

        // REMOVED: Directional lights for performance (they require expensive lighting calculations)
        print("✅ Using ambient-only lighting for maximum performance")
    }

    private func setupPerformanceMonitoring(_ scnView: SCNView, context: Context) {
        // TEMPORARILY DISABLED: PerformanceMonitor overhead was causing performance issues
        // The CADisplayLink at 10 FPS + mach kernel calls were adding CPU load
        print("⚠️ PerformanceMonitor DISABLED for testing (remove overhead)")

        // Set up performance monitoring (commented out)
        // let performanceMonitor = PerformanceMonitor(sceneView: scnView)
        // performanceMonitor.delegate = context.coordinator
        // context.coordinator.performanceMonitor = performanceMonitor
        // performanceMonitor.startMonitoring()

        // Set up periodic reporting (commented out)
        // Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { _ in
        //     let fps = performanceMonitor.averageFramesPerSecond
        //     let memoryMB = performanceMonitor.memoryUsageMB
        //
        //     if fps < 30.0 {
        //         print("⚠️ Performance warning: \(String(format: "%.1f", fps)) FPS, \(String(format: "%.1f", memoryMB)) MB")
        //     } else {
        //         print("✅ Performance: \(String(format: "%.1f", fps)) FPS, \(String(format: "%.1f", memoryMB)) MB")
        //     }
        // }

        // Observe app lifecycle notifications (commented out)
        // NotificationCenter.default.addObserver(
        //     forName: .appDidEnterBackground,
        //     object: nil,
        //     queue: .main
        // ) { [weak performanceMonitor] _ in
        //     performanceMonitor?.pauseMonitoring()
        //     print("⏸ Performance monitoring paused (background)")
        // }
        //
        // NotificationCenter.default.addObserver(
        //     forName: .appDidBecomeActive,
        //     object: nil,
        //     queue: .main
        // ) { [weak performanceMonitor] _ in
        //     performanceMonitor?.resumeMonitoring()
        //     print("▶️ Performance monitoring resumed (active)")
        // }
        //
        // NotificationCenter.default.addObserver(
        //     forName: .appWillResignActive,
        //     object: nil,
        //     queue: .main
        // ) { [weak performanceMonitor] _ in
        //     performanceMonitor?.pauseMonitoring()
        //     print("⏸ Performance monitoring paused (inactive)")
        // }
    }

    private func loadBodyModelAsync(_ scnView: SCNView, context: Context) {
        // Don't modify binding properties here - let the Combine publishers handle it

        // Set up observation of model loader state
        modelLoader.$isLoading
            .receive(on: DispatchQueue.main)
            .assign(to: \.isLoading, on: context.coordinator)
            .store(in: &context.coordinator.cancellables)

        modelLoader.$errorMessage
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { error in
                self.errorMessage = error
                self.isLoading = false
            }
            .store(in: &context.coordinator.cancellables)

        modelLoader.$loadedModel
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { modelNode in
                self.addModelToScene(modelNode, scnView: scnView)
                self.isLoading = false
            }
            .store(in: &context.coordinator.cancellables)

        // Start loading the model - use direct loading to skip retry loops
        Task {
            do {
                let modelNode = try await modelLoader.loadBodyModelDirect()
                await MainActor.run {
                    self.addModelToScene(modelNode, scnView: scnView)
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }

    private func addModelToScene(_ modelNode: SCNNode, scnView: SCNView) {
        // Remove any existing model
        scnView.scene?.rootNode.childNode(withName: "body_model", recursively: false)?.removeFromParentNode()

        // Position the model appropriately
        modelNode.position = SCNVector3(x: 0, y: -0.5, z: 0)
        modelNode.name = "body_model"

        // Apply rendering optimizations to all nodes
        modelNode.enumerateChildNodes { node, _ in
            node.castsShadow = false  // Disable shadow rendering
            node.geometry?.subdivisionLevel = 0  // No subdivision for performance
        }

        scnView.scene?.rootNode.addChildNode(modelNode)
        print("✅ Model added to scene with \(modelNode.childNodes.count) nodes (optimized)")
    }

    
    private func setupGestureRecognizers(_ scnView: SCNView, context: Context) {
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        scnView.addGestureRecognizer(tapGesture)
    }

    private func showError(_ scnView: SCNView, message: String) {
        // Create a fallback 2D view for errors
        let errorView = UIView()
        errorView.backgroundColor = UIColor.systemGray6
        errorView.layer.cornerRadius = 12

        let errorLabel = UILabel()
        errorLabel.text = "3D Model Unavailable\n\(message)"
        errorLabel.textAlignment = .center
        errorLabel.numberOfLines = 0
        errorLabel.textColor = UIColor.systemRed
        errorLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)

        let retryButton = UIButton(type: .system)
        retryButton.setTitle("Retry", for: .normal)
        retryButton.backgroundColor = UIColor.systemBlue
        retryButton.setTitleColor(.white, for: .normal)
        retryButton.layer.cornerRadius = 8

        errorView.addSubview(errorLabel)
        errorView.addSubview(retryButton)

        // Layout constraints would be set up here in a real implementation
        // For now, we'll just log the error
        print("3D Model Error: \(message)")
    }

    private func createSceneKitCacheDirectory() {
        let fileManager = FileManager.default
        let cacheURL = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let sceneKitCacheURL = cacheURL.appendingPathComponent("SceneKit")

        // Create directory if it doesn't exist
        if !fileManager.fileExists(atPath: sceneKitCacheURL.path) {
            do {
                try fileManager.createDirectory(at: sceneKitCacheURL, withIntermediateDirectories: true, attributes: nil)
                print("✅ Created SceneKit cache directory: \(sceneKitCacheURL.path)")
            } catch {
                print("⚠️ Failed to create SceneKit cache directory: \(error)")
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, PerformanceMonitorDelegate {
        var parent: SceneKitView
        private var bodyPartDetector: BodyPartDetector?
        var isLoading: Bool = false
        var cancellables = Set<AnyCancellable>()
        var performanceMonitor: PerformanceMonitor?

        init(_ parent: SceneKitView) {
            self.parent = parent
            super.init()
        }

        deinit {
            performanceMonitor?.stopMonitoring()
        }

        @objc func handleTap(_ gestureRecognize: UIGestureRecognizer) {
            guard let scnView = gestureRecognize.view as? SCNView else { return }

            let location = gestureRecognize.location(in: scnView)

            // Initialize body part detector if needed
            if bodyPartDetector == nil {
                bodyPartDetector = BodyPartDetector(sceneView: scnView)
            }

            // Use body part detector for consistent hit testing
            if let bodyPart = bodyPartDetector?.detectBodyPart(at: location) {
                handleBodyPartSelection(bodyPart, scnView: scnView)
            }
        }

        private func handleBodyPartSelection(_ bodyPartName: String, scnView: SCNView) {
            // Provide haptic feedback
            let impactFeedback = UIImpactFeedbackGenerator(style: .light)
            impactFeedback.impactOccurred()

            // Use body part detector for consistent highlighting
            bodyPartDetector?.highlightBodyPart(bodyPartName)

            // Update selection state
            DispatchQueue.main.async {
                self.parent.selectedBodyPart = bodyPartName
                self.parent.onBodyPartSelected(bodyPartName)
            }

            print("Body part selected: \(bodyPartName)")
        }

        // MARK: - PerformanceMonitorDelegate

        func performanceMetricsUpdated(fps: Double, memoryUsage: UInt64) {
            // Log performance metrics for debugging
            if fps < 30.0 {
                print("🔴 Low FPS detected: \(String(format: "%.1f", fps))")
            }
        }

        func optimizationLevelChanged(_ level: PerformanceMonitor.OptimizationLevel) {
            print("📊 Performance optimization changed to: \(level)")

            // Could notify user about performance changes if needed
            switch level {
            case .none:
                print("✅ Optimal performance")
            case .light:
                print("⚡ Light optimization applied")
            case .medium:
                print("🔧 Medium optimization applied")
            case .aggressive:
                print("⚠️ Aggressive optimization - consider reducing scene complexity")
            }
        }

        func memoryWarningReceived() {
            print("🚨 Memory warning - applying aggressive optimization")

            // Could trigger cleanup of unused resources
            performanceMonitor?.forceOptimizationLevel(.aggressive)
        }

      }
}

// MARK: - Preview

struct SceneKitView_Previews: PreviewProvider {
    static var previews: some View {
        SceneKitView(
            selectedBodyPart: .constant(nil),
            isLoading: .constant(false),
            errorMessage: .constant(nil),
            onBodyPartSelected: { bodyPart in
                print("Selected: \(bodyPart)")
            }
        )
        .frame(height: 400)
    }
}