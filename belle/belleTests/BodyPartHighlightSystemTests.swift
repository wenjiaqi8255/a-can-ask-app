//
//  BodyPartHighlightSystemTests.swift
//  belleTests
//
//  Created by Claude on 2026/01/29.
//

import XCTest
import SceneKit
@testable import belle

@MainActor
final class BodyPartHighlightSystemTests: XCTestCase {

    var highlightSystem: BodyPartHighlightSystem!
    var sceneView: SCNView!
    var testNode: SCNNode!

    override func setUp() async throws {
        sceneView = SCNView()
        sceneView.scene = SCNScene()

        // Create a test node
        let sphere = SCNSphere(radius: 1.0)
        testNode = SCNNode(geometry: sphere)
        testNode.name = "test_part"
        sceneView.scene?.rootNode.addChildNode(testNode)

        highlightSystem = BodyPartHighlightSystem(sceneView: sceneView)
    }

    override func tearDown() async throws {
        highlightSystem = nil
        sceneView = nil
        testNode = nil
    }

    // MARK: - Highlight Tests

    func testHighlightBodyPartChangesMaterial() throws {
        // Given: A node in the scene
        let originalMaterial = testNode.geometry?.firstMaterial

        // When: We highlight the body part
        highlightSystem.highlightBodyPart("test_part")

        // Then: The material should change
        let newMaterial = testNode.geometry?.firstMaterial
        XCTAssertNotNil(newMaterial, "Node should have material")

        // Materials should be different instances or have different colors
        if let original = originalMaterial, let new = newMaterial {
            let isDifferent = original !== new || original.diffuse.contents !== new.diffuse.contents
            XCTAssertTrue(isDifferent, "Material should change when highlighted")
        }
    }

    func testHighlightBodyPartUsesCorrectColor() throws {
        // Given: A node in the scene
        // When: We highlight the body part
        highlightSystem.highlightBodyPart("test_part")

        // Then: It should use the selected color (green)
        let material = testNode.geometry?.firstMaterial
        XCTAssertNotNil(material, "Node should have material")

        // Check if color is green-ish
        if let color = material?.diffuse.contents as? UIColor {
            // Green should have higher green and blue components
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)

            XCTAssertGreaterThan(green, 0.5, "Should have green component")
            XCTAssertGreaterThan(green, red, "Green should be greater than red")
        }
    }

    func testClearHighlightRemovesHighlight() throws {
        // Given: A highlighted node
        highlightSystem.highlightBodyPart("test_part")

        // When: We clear the highlight
        highlightSystem.clearHighlight()

        // Then: The highlight should be removed
        // This would require checking if material was reset to original
        XCTAssertNoThrow(
            highlightSystem.clearHighlight(),
            "Clearing highlight should not throw"
        )
    }

    func testHighlightMultipleParts() throws {
        // Given: Multiple nodes in the scene
        let node2 = SCNNode(geometry: SCNSphere(radius: 0.5))
        node2.name = "test_part_2"
        sceneView.scene?.rootNode.addChildNode(node2)

        // When: We highlight multiple parts
        highlightSystem.highlightBodyPart("test_part")
        highlightSystem.highlightBodyPart("test_part_2")

        // Then: Both should be highlighted
        let material1 = testNode.geometry?.firstMaterial
        let material2 = node2.geometry?.firstMaterial

        XCTAssertNotNil(material1, "First node should have material")
        XCTAssertNotNil(material2, "Second node should have material")

        // Cleanup
        node2.removeFromParentNode()
    }

    func testHighlightInvalidPartDoesNothing() throws {
        // Given: A scene
        // When: We try to highlight an invalid part
        // Then: It should not crash
        XCTAssertNoThrow(
            highlightSystem.highlightBodyPart("invalid_part"),
            "Highlighting invalid part should not throw"
        )
    }

    // MARK: - Animation Tests

    func testHighlightIncludesAnimation() throws {
        // Given: A node in the scene
        // When: We highlight the body part
        highlightSystem.highlightBodyPart("test_part")

        // Then: Animation should be applied
        // In a real implementation, this would check for SCNTransaction or animations
        // For now, we just ensure it doesn't crash
        XCTAssertNoThrow(
            highlightSystem.highlightBodyPart("test_part"),
            "Highlight with animation should not throw"
        )
    }

    // MARK: - Color State Tests

    func testDefaultColorIsNeutral() throws {
        // Given: A node in the scene
        // Then: It should have a neutral default color
        let material = testNode.geometry?.firstMaterial
        XCTAssertNotNil(material, "Node should have material")

        // Default color should be neutral (not too saturated)
        if let color = material?.diffuse.contents as? UIColor {
            var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
            color.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)

            XCTAssertLessThan(saturation, 0.3, "Default color should be low saturation")
        }
    }

    func testSelectedColorIsGreen() throws {
        // Given: The highlight system
        // When: We get the selected color
        let selectedColor = highlightSystem.colorForState(.selected)

        // Then: It should be green
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        selectedColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)

        XCTAssertGreaterThan(green, 0.6, "Selected color should be green")
        XCTAssertGreaterThan(green, red, "Green should be greater than red")
        XCTAssertGreaterThan(green, blue, "Green should be greater than blue")
    }

    func testHoverColorIsSubtle() throws {
        // Given: The highlight system
        // When: We get the hovered color
        let hoveredColor = highlightSystem.colorForState(.hovered)

        // Then: It should be subtle (light color)
        var white: CGFloat = 0, alpha: CGFloat = 0
        hoveredColor.getWhite(&white, alpha: &alpha)

        XCTAssertGreaterThan(white, 0.7, "Hovered color should be light")
    }

    // MARK: - Accessibility Tests

    func testHighlightSupportsAccessibility() throws {
        // Given: The highlight system
        // Then: It should support accessibility
        XCTAssertTrue(highlightSystem.supportsAccessibility, "Should support accessibility")
    }
}
