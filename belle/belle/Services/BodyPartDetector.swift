import Foundation
import SceneKit
import UIKit

struct DetectedBodyRegion {
    let name: String
    let displayName: String
    let boundingBox: BoundingBox
    let centerPoint: SCNVector3
    let color: UIColor
    let accessibilityLabel: String
}

struct BoundingBox {
    let min: SCNVector3
    let max: SCNVector3

    func contains(_ point: SCNVector3) -> Bool {
        return point.x >= min.x && point.x <= max.x &&
               point.y >= min.y && point.y <= max.y &&
               point.z >= min.z && point.z <= max.z
    }

    func intersects(_ ray: SCNVector3, _ origin: SCNVector3) -> Bool {
        // Simple ray-box intersection for hit testing
        // In a real implementation, this would be more sophisticated
        return contains(origin)
    }
}

@MainActor
class BodyPartDetector {

    // MARK: - Properties

    private var sceneView: SCNView?
    private var bodyPartRegions: [String: DetectedBodyRegion] = [:]
    private var highlightedBodyPart: String?
    private var bodyPartNodes: [String: SCNNode] = [:]

    // Highlighting configuration
    private let highlightColor = UIColor.systemYellow
    private let highlightOpacity: Float = 0.7
    private let highlightDuration: TimeInterval = 0.3

    // MARK: - Initialization

    init(sceneView: SCNView) {
        self.sceneView = sceneView
        setupBodyPartRegions()
    }

    // MARK: - Body Part Setup

    private func setupBodyPartRegions() {
        // Define anatomical regions with their properties
        let regions: [DetectedBodyRegion] = [
            DetectedBodyRegion(
                name: "head",
                displayName: "Head",
                boundingBox: BoundingBox(
                    min: SCNVector3(-0.25, 0.75, -0.25),
                    max: SCNVector3(0.25, 1.25, 0.25)
                ),
                centerPoint: SCNVector3(0, 1.0, 0),
                color: .systemTeal,
                accessibilityLabel: "Head and face area"
            ),

            DetectedBodyRegion(
                name: "chest",
                displayName: "Chest",
                boundingBox: BoundingBox(
                    min: SCNVector3(-0.3, 0.1, -0.15),
                    max: SCNVector3(0.3, 0.5, 0.15)
                ),
                centerPoint: SCNVector3(0, 0.3, 0),
                color: .systemBlue,
                accessibilityLabel: "Chest and upper torso area"
            ),

            DetectedBodyRegion(
                name: "abdomen",
                displayName: "Abdomen",
                boundingBox: BoundingBox(
                    min: SCNVector3(-0.25, -0.3, -0.15),
                    max: SCNVector3(0.25, 0.1, 0.15)
                ),
                centerPoint: SCNVector3(0, -0.1, 0),
                color: .systemIndigo,
                accessibilityLabel: "Abdomen and stomach area"
            ),

            DetectedBodyRegion(
                name: "left_shoulder",
                displayName: "Left Shoulder",
                boundingBox: BoundingBox(
                    min: SCNVector3(-0.45, 0.5, -0.1),
                    max: SCNVector3(-0.25, 0.7, 0.1)
                ),
                centerPoint: SCNVector3(-0.35, 0.6, 0),
                color: .systemPurple,
                accessibilityLabel: "Left shoulder area"
            ),

            DetectedBodyRegion(
                name: "right_shoulder",
                displayName: "Right Shoulder",
                boundingBox: BoundingBox(
                    min: SCNVector3(0.25, 0.5, -0.1),
                    max: SCNVector3(0.45, 0.7, 0.1)
                ),
                centerPoint: SCNVector3(0.35, 0.6, 0),
                color: .systemPurple,
                accessibilityLabel: "Right shoulder area"
            ),

            DetectedBodyRegion(
                name: "left_arm",
                displayName: "Left Arm",
                boundingBox: BoundingBox(
                    min: SCNVector3(-0.7, -0.4, -0.1),
                    max: SCNVector3(-0.5, 0.6, 0.1)
                ),
                centerPoint: SCNVector3(-0.6, 0.1, 0),
                color: .systemPink,
                accessibilityLabel: "Left arm including elbow"
            ),

            DetectedBodyRegion(
                name: "right_arm",
                displayName: "Right Arm",
                boundingBox: BoundingBox(
                    min: SCNVector3(0.5, -0.4, -0.1),
                    max: SCNVector3(0.7, 0.6, 0.1)
                ),
                centerPoint: SCNVector3(0.6, 0.1, 0),
                color: .systemPink,
                accessibilityLabel: "Right arm including elbow"
            ),

            DetectedBodyRegion(
                name: "left_hand",
                displayName: "Left Hand",
                boundingBox: BoundingBox(
                    min: SCNVector3(-0.8, -0.5, -0.15),
                    max: SCNVector3(-0.6, -0.3, 0.15)
                ),
                centerPoint: SCNVector3(-0.7, -0.4, 0),
                color: .systemOrange,
                accessibilityLabel: "Left hand and fingers"
            ),

            DetectedBodyRegion(
                name: "right_hand",
                displayName: "Right Hand",
                boundingBox: BoundingBox(
                    min: SCNVector3(0.6, -0.5, -0.15),
                    max: SCNVector3(0.8, -0.3, 0.15)
                ),
                centerPoint: SCNVector3(0.7, -0.4, 0),
                color: .systemOrange,
                accessibilityLabel: "Right hand and fingers"
            ),

            DetectedBodyRegion(
                name: "left_leg",
                displayName: "Left Leg",
                boundingBox: BoundingBox(
                    min: SCNVector3(-0.3, -1.2, -0.1),
                    max: SCNVector3(-0.1, -0.4, 0.1)
                ),
                centerPoint: SCNVector3(-0.2, -0.8, 0),
                color: .systemGreen,
                accessibilityLabel: "Left leg including knee"
            ),

            DetectedBodyRegion(
                name: "right_leg",
                displayName: "Right Leg",
                boundingBox: BoundingBox(
                    min: SCNVector3(0.1, -1.2, -0.1),
                    max: SCNVector3(0.3, -0.4, 0.1)
                ),
                centerPoint: SCNVector3(0.2, -0.8, 0),
                color: .systemGreen,
                accessibilityLabel: "Right leg including knee"
            ),

            DetectedBodyRegion(
                name: "left_foot",
                displayName: "Left Foot",
                boundingBox: BoundingBox(
                    min: SCNVector3(-0.3, -1.5, -0.2),
                    max: SCNVector3(-0.1, -1.3, 0.2)
                ),
                centerPoint: SCNVector3(-0.2, -1.4, 0),
                color: .systemRed,
                accessibilityLabel: "Left foot and ankle"
            ),

            DetectedBodyRegion(
                name: "right_foot",
                displayName: "Right Foot",
                boundingBox: BoundingBox(
                    min: SCNVector3(0.1, -1.5, -0.2),
                    max: SCNVector3(0.3, -1.3, 0.2)
                ),
                centerPoint: SCNVector3(0.2, -1.4, 0),
                color: .systemRed,
                accessibilityLabel: "Right foot and ankle"
            )
        ]

        // Store regions by name
        for region in regions {
            bodyPartRegions[region.name] = region
        }
    }

    // MARK: - Body Part Detection

    func detectBodyPart(at location: CGPoint) -> String? {
        guard let sceneView = sceneView,
              sceneView.scene != nil else {
            return nil
        }

        // Perform hit test
        let hitResults = sceneView.hitTest(location, options: [
            .categoryBitMask: 1,
            .searchMode: SCNHitTestSearchMode.all.rawValue
        ])

        // Check if any hit corresponds to a body part
        for hitResult in hitResults {
            if let bodyPartName = identifyBodyPartFromNode(hitResult.node) {
                return bodyPartName
            }
        }

        return nil
    }

    private func identifyBodyPartFromNode(_ node: SCNNode) -> String? {
        // Direct name check
        if let nodeName = node.name, bodyPartRegions[nodeName] != nil {
            return nodeName
        }

        // Check parent nodes
        var currentNode = node.parent
        while currentNode != nil {
            if let nodeName = currentNode?.name, bodyPartRegions[nodeName] != nil {
                return nodeName
            }
            currentNode = currentNode?.parent
        }

        // Check child nodes
        for child in node.childNodes {
            if let childName = child.name, bodyPartRegions[childName] != nil {
                return childName
            }
        }

        // Position-based detection as fallback
        return detectBodyPartByPosition(node.position)
    }

    private func detectBodyPartByPosition(_ position: SCNVector3) -> String? {
        for (name, region) in bodyPartRegions {
            if region.boundingBox.contains(position) {
                return name
            }
        }
        return nil
    }

    // MARK: - Highlighting System

    func highlightBodyPart(_ name: String) {
        // Remove previous highlight
        removeHighlight()

        guard let region = bodyPartRegions[name] else { return }

        // Create or get highlight node
        let highlightNode = createHighlightNode(for: region)

        // Add to scene
        sceneView?.scene?.rootNode.addChildNode(highlightNode)

        // Store for later removal
        bodyPartNodes[name] = highlightNode
        highlightedBodyPart = name

        // Animate highlight
        animateHighlight(highlightNode)
    }

    func removeHighlight() {
        guard let highlightedBodyPart = highlightedBodyPart else { return }

        if let highlightNode = bodyPartNodes[highlightedBodyPart] {
            animateHighlightRemoval(highlightNode) {
                highlightNode.removeFromParentNode()
            }
        }

        bodyPartNodes.removeValue(forKey: highlightedBodyPart)
        self.highlightedBodyPart = nil
    }

    private func createHighlightNode(for region: DetectedBodyRegion) -> SCNNode {
        // Create a wireframe box for highlighting
        let size = SCNVector3(
            region.boundingBox.max.x - region.boundingBox.min.x,
            region.boundingBox.max.y - region.boundingBox.min.y,
            region.boundingBox.max.z - region.boundingBox.min.z
        )

        let boxGeometry = SCNBox(width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z), chamferRadius: 0.02)
        boxGeometry.firstMaterial?.diffuse.contents = highlightColor
        boxGeometry.firstMaterial?.transparency = CGFloat(highlightOpacity)
        boxGeometry.firstMaterial?.isDoubleSided = true

        let highlightNode = SCNNode(geometry: boxGeometry)
        highlightNode.position = SCNVector3(
            region.boundingBox.min.x + size.x / 2,
            region.boundingBox.min.y + size.y / 2,
            region.boundingBox.min.z + size.z / 2
        )

        // Add subtle glow effect
        addGlowEffect(to: highlightNode)

        return highlightNode
    }

    private func addGlowEffect(to node: SCNNode) {
        // Create a subtle pulsing animation
        let pulseAction = SCNAction.sequence([
            SCNAction.scale(to: 1.05, duration: 1.0),
            SCNAction.scale(to: 1.0, duration: 1.0)
        ])

        let repeatAction = SCNAction.repeatForever(pulseAction)
        node.runAction(repeatAction)
    }

    private func animateHighlight(_ node: SCNNode) {
        node.opacity = 0.0
        let fadeInAction = SCNAction.fadeIn(duration: highlightDuration)
        node.runAction(fadeInAction)
    }

    private func animateHighlightRemoval(_ node: SCNNode, completion: @escaping () -> Void) {
        let fadeOutAction = SCNAction.fadeOut(duration: highlightDuration)
        let completionAction = SCNAction.run { _ in
            completion()
        }
        let sequenceAction = SCNAction.sequence([fadeOutAction, completionAction])
        node.runAction(sequenceAction)
    }

    // MARK: - Body Part Information

    func getBodyPartInfo(_ name: String) -> DetectedBodyRegion? {
        return bodyPartRegions[name]
    }

    func getAllBodyParts() -> [DetectedBodyRegion] {
        return Array(bodyPartRegions.values).sorted { $0.displayName < $1.displayName }
    }

    func getAccessibleBodyParts() -> [(name: String, label: String, hint: String)] {
        return bodyPartRegions.values.map { region in
            (region.name, region.displayName, region.accessibilityLabel)
        }
    }

    // MARK: - Accessibility Support

    func setupAccessibility() {
        guard let sceneView = sceneView else { return }

        // Make body parts accessible
        for (name, region) in bodyPartRegions {
            if let bodyNode = sceneView.scene?.rootNode.childNode(withName: name, recursively: true) {
                bodyNode.isAccessibilityElement = true
                bodyNode.accessibilityLabel = region.displayName
                bodyNode.accessibilityHint = region.accessibilityLabel
                bodyNode.accessibilityValue = "Tap to select this body part"
            }
        }
    }

    // MARK: - State Queries

    var currentlyHighlighted: String? {
        return highlightedBodyPart
    }

    func isBodyPartHighlighted(_ name: String) -> Bool {
        return highlightedBodyPart == name
    }

    // MARK: - Performance Optimization

    func optimizeForPerformance() {
        // Level of Detail (LOD) optimizations
        for (_, node) in bodyPartNodes {
            // Reduce complexity for highlight nodes
            node.geometry?.firstMaterial?.lightingModel = .constant
        }
    }

    // MARK: - Cleanup

    func cleanup() {
        removeHighlight()
        bodyPartNodes.removeAll()
        bodyPartRegions.removeAll()
    }
}