//
//  BodyPartHighlightSystem.swift
//  belle
//
//  Created by Claude on 2026/01/29.
//

import Foundation
import SceneKit
import UIKit
import Combine

// MARK: - HighlightState

enum HighlightState {
    case normal
    case selected
    case hovered
    case invalid
    case related
}

// MARK: - BodyPartHighlightSystem

class BodyPartHighlightSystem: ObservableObject {

    private weak var sceneView: SCNView?
    private var originalMaterials: [String: SCNMaterial] = [:]
    private var highlightedNodes: Set<String> = []

    var supportsAccessibility: Bool = true

    init(sceneView: SCNView) {
        self.sceneView = sceneView
    }

    // MARK: - Public API

    func highlightBodyPart(_ bodyPartID: String) {
        guard let sceneView = sceneView,
              let scene = sceneView.scene,
              let node = findNode(named: bodyPartID, in: scene.rootNode) else {
            return
        }

        // Store original material if not already stored
        if originalMaterials[bodyPartID] == nil {
            originalMaterials[bodyPartID] = node.geometry?.firstMaterial?.copy() as? SCNMaterial
        }

        // Apply highlight material
        let highlightMaterial = materialForState(.selected)
        node.geometry?.firstMaterial = highlightMaterial

        // Add to highlighted set
        highlightedNodes.insert(bodyPartID)

        // Apply animation
        applyHighlightAnimation(to: node)
    }

    func clearHighlight() {
        guard let sceneView = sceneView,
              let scene = sceneView.scene else { return }

        // Restore original materials for all highlighted nodes
        for bodyPartID in highlightedNodes {
            guard let node = findNode(named: bodyPartID, in: scene.rootNode),
                  let originalMaterial = originalMaterials[bodyPartID] else {
                continue
            }
            node.geometry?.firstMaterial = originalMaterial
        }

        // Clear tracking
        highlightedNodes.removeAll()
        originalMaterials.removeAll()
    }

    func setHighlightState(_ state: HighlightState, for bodyPartID: String) {
        switch state {
        case .normal:
            if let originalMaterial = originalMaterials[bodyPartID] {
                guard let sceneView = sceneView,
                      let scene = sceneView.scene,
                      let node = findNode(named: bodyPartID, in: scene.rootNode) else {
                    return
                }
                node.geometry?.firstMaterial = originalMaterial
            }

        case .selected, .hovered, .invalid, .related:
            highlightBodyPart(bodyPartID)
        }
    }

    func colorForState(_ state: HighlightState) -> UIColor {
        switch state {
        case .normal:
            return UIColor(white: 0.9, alpha: 1.0) // Neutral gray

        case .selected:
            return UIColor(red: 0.51, green: 0.91, blue: 0.47, alpha: 1.0) // Soft green #82E777

        case .hovered:
            return UIColor(white: 0.95, alpha: 1.0) // Light gray for hover

        case .invalid:
            return UIColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 1.0) // Red tint

        case .related:
            return UIColor(red: 0.3, green: 0.6, blue: 1.0, alpha: 1.0) // Blue tint
        }
    }

    // MARK: - Private Methods

    private func findNode(named name: String, in rootNode: SCNNode) -> SCNNode? {
        // Search for node with matching name
        if rootNode.name == name {
            return rootNode
        }

        for child in rootNode.childNodes {
            if let found = findNode(named: name, in: child) {
                return found
            }
        }

        return nil
    }

    private func materialForState(_ state: HighlightState) -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = colorForState(state)

        // Add subtle emission for selected state
        if case .selected = state {
            material.emission.contents = UIColor(red: 0.2, green: 0.4, blue: 0.2, alpha: 1.0)
        }

        return material
    }

    private func applyHighlightAnimation(to node: SCNNode) {
        // Create smooth scale animation
        let scaleUp = SCNAction.scale(to: 1.05, duration: 0.15)
        scaleUp.timingMode = .easeInEaseOut

        let scaleDown = SCNAction.scale(to: 1.0, duration: 0.15)
        scaleDown.timingMode = .easeInEaseOut

        let sequence = SCNAction.sequence([scaleUp, scaleDown])
        node.runAction(sequence)
    }

    // MARK: - Accessibility

    func accessibilityLabel(for bodyPartID: String) -> String? {
        guard let taxonomy = BodyPartTaxonomy.shared.bodyPart(forID: bodyPartID) else {
            return nil
        }

        var label = taxonomy.localizedDescription

        if highlightedNodes.contains(bodyPartID) {
            label += ", selected"
        }

        return label
    }
}
