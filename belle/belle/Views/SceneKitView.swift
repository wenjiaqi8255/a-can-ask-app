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

    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.scene = SCNScene()

        // Configure the scene view
        scnView.backgroundColor = UIColor.clear
        scnView.allowsCameraControl = true
        scnView.autoenablesDefaultLighting = true
        scnView.defaultCameraController.interactionMode = .orbitTurntable

        // Enable antialiasing for smooth rendering
        scnView.antialiasingMode = .multisampling4X

        // Set up the camera
        setupCamera(scnView)

        // Set up lighting
        setupLighting(scnView)

        // Set up performance monitoring
        setupPerformanceMonitoring(scnView, context: context)

        // Set up gesture recognizers
        setupGestureRecognizers(scnView, context: context)

        // Load the 3D body model asynchronously
        loadBodyModelAsync(scnView, context: context)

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

        // Ambient light
        let ambientLight = SCNNode()
        ambientLight.light = SCNLight()
        ambientLight.light!.type = .ambient
        ambientLight.light!.color = UIColor(white: 0.4, alpha: 1.0)
        scnView.scene?.rootNode.addChildNode(ambientLight)

        // Key light (main directional light)
        let keyLight = SCNNode()
        keyLight.light = SCNLight()
        keyLight.light!.type = .directional
        keyLight.light!.color = UIColor(white: 0.8, alpha: 1.0)
        keyLight.position = SCNVector3(x: 0, y: 10, z: 10)
        scnView.scene?.rootNode.addChildNode(keyLight)

        // Fill light
        let fillLight = SCNNode()
        fillLight.light = SCNLight()
        fillLight.light!.type = .directional
        fillLight.light!.color = UIColor(white: 0.3, alpha: 1.0)
        fillLight.position = SCNVector3(x: -5, y: 5, z: -5)
        scnView.scene?.rootNode.addChildNode(fillLight)
    }

    private func setupPerformanceMonitoring(_ scnView: SCNView, context: Context) {
        // Set up performance monitoring
        let performanceMonitor = PerformanceMonitor(sceneView: scnView)
        performanceMonitor.delegate = context.coordinator
        context.coordinator.performanceMonitor = performanceMonitor

        // Start monitoring
        performanceMonitor.startMonitoring()

        // Set up periodic reporting
        Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { _ in
            let fps = performanceMonitor.averageFramesPerSecond
            let memoryMB = performanceMonitor.memoryUsageMB

            if fps < 30.0 {
                print("⚠️ Performance warning: \(String(format: "%.1f", fps)) FPS, \(String(format: "%.1f", memoryMB)) MB")
            } else {
                print("✅ Performance: \(String(format: "%.1f", fps)) FPS, \(String(format: "%.1f", memoryMB)) MB")
            }
        }
    }

    private func loadBodyModelAsync(_ scnView: SCNView, context: Context) {
        // Start loading immediately with the loading indicator
        isLoading = true
        errorMessage = nil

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

        // Start loading the model
        Task {
            do {
                let modelNode = try await modelLoader.loadBodyModel()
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

        scnView.scene?.rootNode.addChildNode(modelNode)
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