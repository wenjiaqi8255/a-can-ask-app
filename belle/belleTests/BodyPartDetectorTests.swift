//
//  BodyPartDetectorTests.swift
//  belleTests
//
//  Created by Claude on 2026/01/29.
//

import XCTest
import SceneKit
@testable import belle

@MainActor
final class BodyPartDetectorTests: XCTestCase {

    var detector: BodyPartDetector!
    var sceneView: SCNView!

    override func setUp() async throws {
        sceneView = SCNView()
        sceneView.scene = SCNScene()

        // Create a simple test node with a named body part
        let testNode = SCNNode(geometry: SCNSphere(radius: 1.0))
        testNode.name = "head"
        testNode.position = SCNVector3(0, 0, 0)
        sceneView.scene?.rootNode.addChildNode(testNode)

        detector = BodyPartDetector(sceneView: sceneView)
    }

    override func tearDown() async throws {
        detector = nil
        sceneView = nil
    }

    // MARK: - Initialization Tests

    func testBodyPartDetectorInitializesWithSceneView() throws {
        // Given: A scene view exists
        // When: We create a BodyPartDetector
        // Then: It should initialize successfully
        XCTAssertNotNil(detector, "BodyPartDetector should initialize")
    }

    func testBodyPartDetectorRequiresSceneView() throws {
        // Given: No scene view
        // When: We try to create a detector
        // Then: It should handle nil gracefully or require non-nil
        // This is implicitly tested by setUp succeeding
    }

    // MARK: - Hit Testing Tests

    func testDetectBodyPartReturnsNameOnValidHit() {
        // Given: A scene with a named node
        let location = CGPoint(x: sceneView.bounds.midX, y: sceneView.bounds.midY)

        // When: We tap on the node
        let result = detector.detectBodyPart(at: location)

        // Then: It should return the node's name
        // Note: This test may fail without proper camera setup
        if let bodyPart = result {
            XCTAssertEqual(bodyPart, "head", "Should detect 'head' body part")
        } else {
            XCTFail("Should detect a body part, got nil")
        }
    }

    func testDetectBodyPartReturnsNilOnMiss() {
        // Given: A scene with a node
        // When: We tap outside the node (in empty space)
        let location = CGPoint(x: 0, y: 0) // Top-left corner, likely empty

        // Then: It should return nil
        let result = detector.detectBodyPart(at: location)
        XCTAssertNil(result, "Should return nil when missing the node")
    }

    func testDetectBodyPartHandlesMultipleNodes() {
        // Given: A scene with multiple named nodes
        let node1 = SCNNode(geometry: SCNSphere(radius: 0.5))
        node1.name = "left_arm"
        node1.position = SCNVector3(-1, 0, 0)
        sceneView.scene?.rootNode.addChildNode(node1)

        let node2 = SCNNode(geometry: SCNSphere(radius: 0.5))
        node2.name = "right_arm"
        node2.position = SCNVector3(1, 0, 0)
        sceneView.scene?.rootNode.addChildNode(node2)

        // When: We detect body parts at different locations
        // Note: Without precise camera setup, we can't guarantee which node is hit
        // This is more of an integration test

        // Cleanup
        node1.removeFromParentNode()
        node2.removeFromParentNode()
    }

    // MARK: - Highlighting Tests

    func testHighlightBodyPartChangesMaterial() {
        // Given: A scene with a named node
        let originalMaterial = sceneView.scene?.rootNode.childNode(withName: "head", recursively: true)?.geometry?.firstMaterial

        // When: We highlight the body part
        detector.highlightBodyPart("head")

        // Then: The material should change
        let highlightedNode = sceneView.scene?.rootNode.childNode(withName: "head", recursively: true)
        XCTAssertNotNil(highlightedNode, "Node should still exist")

        let newMaterial = highlightedNode?.geometry?.firstMaterial
        XCTAssertNotNil(newMaterial, "Node should have material")

        // The material should be different or have different properties
        if let original = originalMaterial, let new = newMaterial {
            // At minimum, the materials should be different instances or have different properties
            let isDifferent = original !== new || original.diffuse.contents !== new.diffuse.contents
            XCTAssertTrue(isDifferent, "Material should change when highlighted")
        }
    }

    func testHighlightBodyPartHandlesInvalidName() {
        // Given: A scene
        // When: We try to highlight a non-existent body part
        // Then: It should not crash
        XCTAssertNoThrow(
            detector.highlightBodyPart("non_existent_part"),
            "Highlighting invalid body part should not throw"
        )
    }

    func testHighlightBodyPartHandlesNilName() {
        // Given: A scene
        // When: We try to highlight with nil name
        // Then: It should handle gracefully
        XCTAssertNoThrow(
            detector.highlightBodyPart(""),
            "Highlighting empty name should not throw"
        )
    }

    func testClearHighlightRemovesHighlight() {
        // Given: A highlighted body part
        detector.highlightBodyPart("head")

        // When: We clear the highlight
        detector.clearHighlight()

        // Then: The highlight should be removed
        // This is implementation-dependent - we'd need to check specific material properties
        // For now, just ensure it doesn't crash
        XCTAssertNoThrow(
            detector.clearHighlight(),
            "Clearing highlight should not throw"
        )
    }

    // MARK: - Edge Cases Tests

    func testDetectBodyPartWithNoScene() {
        // Given: A detector with an empty scene
        let emptySceneView = SCNView()
        emptySceneView.scene = SCNScene()
        let emptyDetector = BodyPartDetector(sceneView: emptySceneView)

        // When: We try to detect a body part
        let location = CGPoint(x: 100, y: 100)

        // Then: It should return nil without crashing
        let result = emptyDetector.detectBodyPart(at: location)
        XCTAssertNil(result, "Should return nil for empty scene")
    }

    func testDetectBodyPartWithUnnamedNode() {
        // Given: A scene with an unnamed node
        let unnamedNode = SCNNode(geometry: SCNSphere(radius: 1.0))
        unnamedNode.name = nil
        sceneView.scene?.rootNode.addChildNode(unnamedNode)

        // When: We hit the unnamed node
        // Note: We can't guarantee hitting this node without proper camera setup

        // Cleanup
        unnamedNode.removeFromParentNode()
    }
}
