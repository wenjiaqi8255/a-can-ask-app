import Foundation
import SceneKit
import UIKit

protocol GestureHandlerDelegate: AnyObject {
    func didTapBodyPart(_ bodyPart: String)
    func didStartRotation()
    func didEndRotation()
    func didStartZoom()
    func didEndZoom()
    func didPan(_ translation: CGPoint)
    func didPinch(_ scale: CGFloat)
}

class GestureHandler: NSObject {

    // MARK: - Properties

    weak var delegate: GestureHandlerDelegate?
    weak var sceneView: SCNView?

    private var cameraController: CameraController?
    private var lastPanPoint: CGPoint = .zero
    private var initialRotation: SCNVector4?
    private var isRotating = false
    private var isZooming = false

    // Gesture configuration
    private let tapThreshold: TimeInterval = 0.3
    private let panThreshold: CGFloat = 5.0
    private let zoomSensitivity: CGFloat = 0.001

    // MARK: - Initialization

    init(sceneView: SCNView, cameraController: CameraController? = nil) {
        self.sceneView = sceneView
        self.cameraController = cameraController
        super.init()
        setupGestureRecognizers()
    }

    // MARK: - Gesture Setup

    private func setupGestureRecognizers() {
        guard let sceneView = sceneView else { return }

        // Tap gesture for body part selection
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tapGesture.numberOfTapsRequired = 1
        sceneView.addGestureRecognizer(tapGesture)

        // Pan gesture for rotation and panning
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        sceneView.addGestureRecognizer(panGesture)

        // Pinch gesture for zooming
        let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        sceneView.addGestureRecognizer(pinchGesture)

        // Configure gesture recognizer dependencies
        panGesture.require(toFail: tapGesture)
        pinchGesture.require(toFail: tapGesture)
    }

    // MARK: - Tap Gesture Handling

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard let sceneView = sceneView else { return }

        let location = gesture.location(in: sceneView)

        // Perform hit test
        let hitResults = performHitTest(location: location)

        if let firstHit = hitResults.first {
            handleBodyPartTap(firstHit.node)
        } else {
            // Deselect if tapping on empty space
            handleDeselection()
        }

        // Provide haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
    }

    private func performHitTest(location: CGPoint) -> [SCNHitTestResult] {
        guard let sceneView = sceneView else { return [] }

        return sceneView.hitTest(location, options: [
            .categoryBitMask: 1,
            .searchMode: SCNHitTestSearchMode.all.rawValue,
            .ignoreChildNodes: false
        ])
    }

    private func handleBodyPartTap(_ node: SCNNode) {
        // Check if we hit a body part region
        guard let bodyPartName = node.name,
              bodyPartName != "body_model",
              bodyPartName != "" else { return }

        delegate?.didTapBodyPart(bodyPartName)
        print("Body part tapped: \(bodyPartName)")
    }

    private func handleDeselection() {
        // Handle tap on empty space - could be used to deselect
        print("Tapped on empty space")
    }

    // MARK: - Pan Gesture Handling

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let sceneView = sceneView else { return }

        let translation = gesture.translation(in: sceneView)

        switch gesture.state {
        case .began:
            lastPanPoint = .zero
            isRotating = true
            delegate?.didStartRotation()

        case .changed:
            let delta = CGPoint(
                x: translation.x - lastPanPoint.x,
                y: translation.y - lastPanPoint.y
            )

            if abs(delta.x) > panThreshold || abs(delta.y) > panThreshold {
                handleRotation(delta: delta)
                delegate?.didPan(translation)
            }

            lastPanPoint = translation

        case .ended:
            isRotating = false
            delegate?.didEndRotation()
            applyMomentum(velocity: gesture.velocity(in: sceneView))

        case .cancelled:
            isRotating = false
            delegate?.didEndRotation()

        default:
            break
        }
    }

    private func handleRotation(delta: CGPoint) {
        guard let sceneView = sceneView,
              let cameraNode = sceneView.pointOfView else { return }

        // Calculate rotation angles
        let rotationSensitivity: Float = 0.005
        let xRotation = Float(delta.y) * rotationSensitivity
        let yRotation = Float(delta.x) * rotationSensitivity

        // Apply rotation around world axes
        let xRotationQuaternion = SCNQuaternion(
            x: sin(xRotation / 2),
            y: 0,
            z: 0,
            w: cos(xRotation / 2)
        )

        let yRotationQuaternion = SCNQuaternion(
            x: 0,
            y: sin(yRotation / 2),
            z: 0,
            w: cos(yRotation / 2)
        )

        // Combine rotations
        let combinedRotation = SCNQuaternion(
            x: xRotationQuaternion.x,
            y: yRotationQuaternion.y,
            z: xRotationQuaternion.z + yRotationQuaternion.z,
            w: xRotationQuaternion.w * yRotationQuaternion.w - xRotationQuaternion.x * yRotationQuaternion.x - yRotationQuaternion.y * yRotationQuaternion.y
        )

        cameraNode.rotation = SCNVector4(combinedRotation.x, combinedRotation.y, combinedRotation.z, combinedRotation.w)
    }

    private func applyMomentum(velocity: CGPoint) {
        guard let sceneView = sceneView,
              let cameraNode = sceneView.pointOfView else { return }

        let momentumFactor: Float = 0.1
        let xVelocity = Float(velocity.x) * momentumFactor * 0.01
        let yVelocity = Float(velocity.y) * momentumFactor * 0.01

        guard abs(xVelocity) > 0.01 || abs(yVelocity) > 0.01 else { return }

        // Apply momentum as a gradual deceleration
        let momentumAction = SCNAction.customAction(duration: 0.5) { node, elapsedTime in
            let progress = elapsedTime / 0.5
            let deceleration = 1.0 - progress

            if deceleration > 0.01 {
                let xRotation = CGFloat(xVelocity) * deceleration * 0.016 // 60fps timestep
                let yRotation = CGFloat(yVelocity) * deceleration * 0.016

                node.transform = SCNMatrix4Rotate(
                    node.transform,
                    Float(xRotation),
                    0, 1, 0
                )
                node.transform = SCNMatrix4Rotate(
                    node.transform,
                    Float(yRotation),
                    1, 0, 0
                )
            }
        }

        cameraNode.runAction(momentumAction)
    }

    // MARK: - Pinch Gesture Handling

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        switch gesture.state {
        case .began:
            isZooming = true
            delegate?.didStartZoom()

        case .changed:
            let scale = gesture.scale
            handleZoom(scale: scale)
            delegate?.didPinch(scale)

            // Reset scale to accumulate properly
            gesture.scale = 1.0

        case .ended:
            isZooming = false
            delegate?.didEndZoom()

        case .cancelled:
            isZooming = false
            delegate?.didEndZoom()

        default:
            break
        }
    }

    private func handleZoom(scale: CGFloat) {
        cameraController?.setZoomLevel(Float(scale))
    }

    // MARK: - Accessibility Support

    func setupAccessibilitySupport() {
        guard let sceneView = sceneView else { return }

        // Make the 3D view accessible for VoiceOver
        sceneView.isAccessibilityElement = true
        sceneView.accessibilityLabel = "3D body model"
        sceneView.accessibilityHint = "Tap to select body parts, drag to rotate, pinch to zoom"

        // Add accessibility for common body parts
        setupBodyPartAccessibility()
    }

    private func setupBodyPartAccessibility() {
        guard let sceneView = sceneView,
              let bodyModel = sceneView.scene?.rootNode.childNode(withName: "body_model", recursively: false) else { return }

        // Define accessibility labels for body parts
        let bodyPartLabels: [String: String] = [
            "head": "Head",
            "chest": "Chest",
            "abdomen": "Abdomen",
            "left_shoulder": "Left shoulder",
            "right_shoulder": "Right shoulder",
            "left_arm": "Left arm",
            "right_arm": "Right arm",
            "left_hand": "Left hand",
            "right_hand": "Right hand",
            "left_leg": "Left leg",
            "right_leg": "Right leg",
            "left_foot": "Left foot",
            "right_foot": "Right foot"
        ]

        for (bodyPartName, label) in bodyPartLabels {
            if let bodyPartNode = bodyModel.childNode(withName: bodyPartName, recursively: true) {
                bodyPartNode.isAccessibilityElement = true
                bodyPartNode.accessibilityLabel = label
                bodyPartNode.accessibilityHint = "Double-tap to select this body part"
            }
        }
    }

    // MARK: - Performance Monitoring

    func startPerformanceMonitoring() {
        // Monitor frame rate and optimize interactions
        // This would integrate with performance monitoring systems
    }

    // MARK: - Gesture Configuration

    func configureGestureSensitivity(pan: CGFloat = 1.0, zoom: CGFloat = 1.0) {
        // Allow dynamic adjustment of gesture sensitivity
        // This would be useful for accessibility settings
    }

    // MARK: - State Queries

    var isCurrentlyRotating: Bool {
        return isRotating
    }

    var isCurrentlyZooming: Bool {
        return isZooming
    }

    // MARK: - Cleanup

    deinit {
        // Remove gesture recognizers
        guard let sceneView = sceneView else { return }

        sceneView.gestureRecognizers?.forEach { recognizer in
            sceneView.removeGestureRecognizer(recognizer)
        }
    }
}