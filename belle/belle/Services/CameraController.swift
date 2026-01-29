import Foundation
import SceneKit
import UIKit

class CameraController {

    // MARK: - Properties

    private weak var sceneView: SCNView?
    private var cameraNode: SCNNode?

    // Camera constraints
    private let minDistance: Float = 1.5
    private let maxDistance: Float = 8.0
    private let minElevation: Float = -1.0
    private let maxElevation: Float = 2.0

    // Animation properties
    private var currentAnimation: SCNAction?

    // MARK: - Initialization

    init(sceneView: SCNView) {
        self.sceneView = sceneView
        setupCamera()
    }

    // MARK: - Camera Setup

    private func setupCamera() {
        guard let sceneView = sceneView else { return }

        // Create camera node
        cameraNode = SCNNode()
        cameraNode?.camera = SCNCamera()
        cameraNode?.position = SCNVector3(x: 0, y: 0, z: 2.5)

        // Configure camera properties
        cameraNode?.camera?.fieldOfView = 60.0
        cameraNode?.camera?.zNear = 0.1
        cameraNode?.camera?.zFar = 100.0
        cameraNode?.camera?.usesOrthographicProjection = false

        // Add camera to scene
        sceneView.scene?.rootNode.addChildNode(cameraNode!)

        // Set initial camera controller
        setupCameraController()
    }

    private func setupCameraController() {
        guard let sceneView = sceneView else { return }

        // Configure built-in camera controller for basic interaction
        sceneView.allowsCameraControl = true
        sceneView.defaultCameraController.interactionMode = .orbitTurntable
        sceneView.defaultCameraController.inertiaEnabled = true
        sceneView.defaultCameraController.maximumHorizontalAngle = 180
        sceneView.defaultCameraController.minimumHorizontalAngle = -180
        sceneView.defaultCameraController.maximumVerticalAngle = 89
        sceneView.defaultCameraController.minimumVerticalAngle = -89
    }

    // MARK: - Camera Positioning

    func resetToInitialPosition(animated: Bool = true) {
        let targetPosition = SCNVector3(x: 0, y: 0, z: 2.5)
        let targetRotation = SCNVector4(x: 0, y: 0, z: 0, w: 1)

        if animated {
            moveToPosition(targetPosition, rotation: targetRotation, duration: 0.5)
        } else {
            cameraNode?.position = targetPosition
            cameraNode?.rotation = targetRotation
        }
    }

    func focusOnBodyPart(_ bodyPartName: String, animated: Bool = true) {
        // Calculate optimal camera position for specific body part
        let targetPosition = calculatePositionForBodyPart(bodyPartName)

        if animated {
            let duration: TimeInterval = 0.8
            moveToPosition(targetPosition, rotation: SCNVector4(0, 1, 0, 0), duration: duration)
        } else {
            cameraNode?.position = targetPosition
        }
    }

    private func calculatePositionForBodyPart(_ bodyPartName: String) -> SCNVector3 {
        // Define optimal camera positions for different body parts
        let bodyPartPositions: [String: SCNVector3] = [
            "head": SCNVector3(x: 0, y: 0.5, z: 1.8),
            "chest": SCNVector3(x: 0, y: 0.2, z: 2.2),
            "abdomen": SCNVector3(x: 0, y: -0.1, z: 2.2),
            "left_shoulder": SCNVector3(x: 0.8, y: 0.3, z: 2.0),
            "right_shoulder": SCNVector3(x: -0.8, y: 0.3, z: 2.0),
            "left_arm": SCNVector3(x: 1.2, y: 0.1, z: 2.0),
            "right_arm": SCNVector3(x: -1.2, y: 0.1, z: 2.0),
            "left_hand": SCNVector3(x: 1.0, y: -0.4, z: 2.0),
            "right_hand": SCNVector3(x: -1.0, y: -0.4, z: 2.0),
            "left_leg": SCNVector3(x: 0.5, y: -0.8, z: 2.5),
            "right_leg": SCNVector3(x: -0.5, y: -0.8, z: 2.5),
            "left_foot": SCNVector3(x: 0.5, y: -1.4, z: 2.5),
            "right_foot": SCNVector3(x: -0.5, y: -1.4, z: 2.5)
        ]

        return bodyPartPositions[bodyPartName] ?? SCNVector3(x: 0, y: 0, z: 2.5)
    }

    private func moveToPosition(_ position: SCNVector3, rotation: SCNVector4, duration: TimeInterval) {
        guard let cameraNode = cameraNode else { return }

        // Stop any existing animation
        cameraNode.removeAllActions()

        // Create smooth movement animation
        let moveAction = SCNAction.move(to: SCNVector3(position.x, position.y, position.z), duration: duration)
        moveAction.timingMode = .easeInEaseOut

        let rotateAction = SCNAction.rotateTo(x: CGFloat(rotation.x), y: CGFloat(rotation.y), z: CGFloat(rotation.z), duration: duration)
        rotateAction.timingMode = .easeInEaseOut

        let groupAction = SCNAction.group([moveAction, rotateAction])
        currentAnimation = groupAction

        cameraNode.runAction(groupAction, forKey: "cameraMovement")
    }

    // MARK: - Zoom Control

    func zoomIn() {
        guard let cameraNode = cameraNode else { return }

        let currentDistance = distanceFromOrigin()
        let newDistance = max(minDistance, currentDistance * 0.8)
        let scale = newDistance / currentDistance

        cameraNode.position = SCNVector3(
            cameraNode.position.x * scale,
            cameraNode.position.y * scale,
            cameraNode.position.z * scale
        )
    }

    func zoomOut() {
        guard let cameraNode = cameraNode else { return }

        let currentDistance = distanceFromOrigin()
        let newDistance = min(maxDistance, currentDistance * 1.2)
        let scale = newDistance / currentDistance

        cameraNode.position = SCNVector3(
            cameraNode.position.x * scale,
            cameraNode.position.y * scale,
            cameraNode.position.z * scale
        )
    }

    func setZoomLevel(_ level: Float) {
        guard let cameraNode = cameraNode else { return }

        // Normalize level to 0.0 - 1.0 range
        let normalizedLevel = max(0.0, min(1.0, level))
        let targetDistance = minDistance + (maxDistance - minDistance) * (1.0 - normalizedLevel)
        let currentDistance = distanceFromOrigin()
        let scale = targetDistance / currentDistance

        cameraNode.position = SCNVector3(
            cameraNode.position.x * scale,
            cameraNode.position.y * scale,
            cameraNode.position.z * scale
        )
    }

    private func distanceFromOrigin() -> Float {
        guard let cameraNode = cameraNode else { return 2.5 }

        return sqrt(
            cameraNode.position.x * cameraNode.position.x +
            cameraNode.position.y * cameraNode.position.y +
            cameraNode.position.z * cameraNode.position.z
        )
    }

    // MARK: - Camera Constraints

    func enforceConstraints() {
        guard let cameraNode = cameraNode else { return }

        // Apply distance constraints
        let currentDistance = distanceFromOrigin()
        if currentDistance < minDistance {
            let scale = minDistance / currentDistance
            cameraNode.position = SCNVector3(
                cameraNode.position.x * scale,
                cameraNode.position.y * scale,
                cameraNode.position.z * scale
            )
        } else if currentDistance > maxDistance {
            let scale = maxDistance / currentDistance
            cameraNode.position = SCNVector3(
                cameraNode.position.x * scale,
                cameraNode.position.y * scale,
                cameraNode.position.z * scale
            )
        }

        // Apply elevation constraints
        if cameraNode.position.y < minElevation {
            cameraNode.position.y = minElevation
        } else if cameraNode.position.y > maxElevation {
            cameraNode.position.y = maxElevation
        }
    }

    // MARK: - Animation Control

    func stopCurrentAnimation() {
        cameraNode?.removeAllActions()
        currentAnimation = nil
    }

    func addIdleAnimation() {
        guard let cameraNode = cameraNode else { return }

        // Create subtle idle animation
        let rotateAction = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 30.0)
        let repeatAction = SCNAction.repeatForever(rotateAction)
        repeatAction.timingMode = .linear

        cameraNode.runAction(repeatAction, forKey: "idleAnimation")
    }

    func removeIdleAnimation() {
        cameraNode?.removeAction(forKey: "idleAnimation")
    }

    // MARK: - Camera State

    var currentPosition: SCNVector3 {
        return cameraNode?.position ?? SCNVector3Zero
    }

    var currentRotation: SCNVector4 {
        return cameraNode?.rotation ?? SCNVector4Zero
    }

    var currentDistance: Float {
        return distanceFromOrigin()
    }

    // MARK: - Cleanup

    deinit {
        stopCurrentAnimation()
        cameraNode?.removeFromParentNode()
    }
}