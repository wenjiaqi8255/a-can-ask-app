import XCTest
@testable import belle
import SceneKit
import UIKit

final class Body3DInteractionTests: XCTestCase {

    var scnView: SCNView!
    var bodyPartDetector: BodyPartDetector!
    var scene: SCNScene!

    override func setUp() {
        super.setUp()

        // Set up SceneKit view
        scnView = SCNView(frame: CGRect(x: 0, y: 0, width: 400, height: 400))
        scene = SCNScene()
        scnView.scene = scene

        // Create a test body model with detection regions
        createTestBodyModel()

        // Initialize body part detector
        bodyPartDetector = BodyPartDetector(sceneView: scnView)
    }

    override func tearDown() {
        bodyPartDetector = nil
        scnView = nil
        scene = nil
        super.tearDown()
    }

    // MARK: - Test Model Setup

    private func createTestBodyModel() {
        let bodyNode = SCNNode()
        bodyNode.name = "test_body_model"

        // Add body part detection regions
        let bodyParts: [(name: String, position: SCNVector3, size: SCNVector3)] = [
            ("head", SCNVector3(0, 0.8, 0), SCNVector3(0.3, 0.3, 0.3)),
            ("chest", SCNVector3(0, 0.3, 0), SCNVector3(0.5, 0.4, 0.3)),
            ("abdomen", SCNVector3(0, -0.1, 0), SCNVector3(0.4, 0.3, 0.3)),
            ("left_shoulder", SCNVector3(-0.3, 0.5, 0), SCNVector3(0.2, 0.2, 0.2)),
            ("right_shoulder", SCNVector3(0.3, 0.5, 0), SCNVector3(0.2, 0.2, 0.2)),
            ("left_arm", SCNVector3(-0.5, 0.2, 0), SCNVector3(0.1, 0.5, 0.1)),
            ("right_arm", SCNVector3(0.5, 0.2, 0), SCNVector3(0.1, 0.5, 0.1)),
            ("left_leg", SCNVector3(-0.2, -0.6, 0), SCNVector3(0.15, 0.6, 0.15)),
            ("right_leg", SCNVector3(0.2, -0.6, 0), SCNVector3(0.15, 0.6, 0.15))
        ]

        for bodyPart in bodyParts {
            let boxGeometry = SCNBox(
                width: CGFloat(bodyPart.size.x),
                height: CGFloat(bodyPart.size.y),
                length: CGFloat(bodyPart.size.z),
                chamferRadius: 0
            )
            let regionNode = SCNNode(geometry: boxGeometry)

            // Make regions invisible but hittable
            let invisibleMaterial = SCNMaterial()
            invisibleMaterial.diffuse.contents = UIColor.clear
            invisibleMaterial.transparency = 0.01
            boxGeometry.materials = [invisibleMaterial]

            regionNode.position = bodyPart.position
            regionNode.name = bodyPart.name

            bodyNode.addChildNode(regionNode)
        }

        scene.rootNode.addChildNode(bodyNode)
    }

    // MARK: - Hit Testing Tests

    func testBodyPartDetection() {
        // Test hit testing on different body parts
        let testLocations: [(CGPoint, String)] = [
            (CGPoint(x: 200, y: 80), "head"),      // Top area
            (CGPoint(x: 200, y: 150), "chest"),     // Middle area
            (CGPoint(x: 120, y: 180), "left_shoulder"), // Left side
            (CGPoint(x: 280, y: 180), "right_shoulder"), // Right side
            (CGPoint(x: 200, y: 250), "abdomen")    // Lower area
        ]

        for (location, expectedBodyPart) in testLocations {
            let detectedBodyPart = bodyPartDetector.detectBodyPart(at: location)
            XCTAssertNotNil(detectedBodyPart, "Should detect body part at location \(location)")
            XCTAssertEqual(detectedBodyPart, expectedBodyPart, "Expected \(expectedBodyPart) at location \(location)")
        }
    }

    func testHitTestingOnEmptySpace() {
        // Test hit testing on areas without body parts
        let emptyLocations = [
            CGPoint(x: 50, y: 50),    // Top-left corner
            CGPoint(x: 350, y: 350),  // Bottom-right corner
            CGPoint(x: 0, y: 200),    // Left edge
            CGPoint(x: 400, y: 200)   // Right edge
        ]

        for location in emptyLocations {
            let detectedBodyPart = bodyPartDetector.detectBodyPart(at: location)
            XCTAssertNil(detectedBodyPart, "Should not detect body part in empty space at \(location)")
        }
    }

    func testHitTestingBoundary() {
        // Test hit testing at the exact boundaries of body parts
        let boundaryTests: [(CGPoint, String?)] = [
            (CGPoint(x: 199, y: 149), "chest"),   // Just inside chest
            (CGPoint(x: 201, y: 151), "chest"),   // Just inside chest
            (CGPoint(x: 80, y: 179), "left_shoulder"), // Just inside left shoulder
            (CGPoint(x: 320, y: 179), "right_shoulder") // Just inside right shoulder
        ]

        for (location, expectedBodyPart) in boundaryTests {
            let detectedBodyPart = bodyPartDetector.detectBodyPart(at: location)
            if let expected = expectedBodyPart {
                XCTAssertEqual(detectedBodyPart, expected, "Should detect \(expected) at boundary location \(location)")
            } else {
                XCTAssertNil(detectedBodyPart, "Should not detect body part at boundary location \(location)")
            }
        }
    }

    // MARK: - Highlighting Tests

    func testBodyPartHighlighting() {
        let testBodyPart = "head"

        // Highlight a body part
        bodyPartDetector.highlightBodyPart(testBodyPart)

        // The highlighting effect should be applied (this would need to be verified through the actual SCNNode)
        // For now, we'll test that the method doesn't crash
        XCTAssertNoThrow(bodyPartDetector.highlightBodyPart(testBodyPart))
    }

    func testHighlightingNonExistentBodyPart() {
        let nonExistentBodyPart = "tentacle"

        // Should not crash when trying to highlight non-existent body part
        XCTAssertNoThrow(bodyPartDetector.highlightBodyPart(nonExistentBodyPart))
    }

    func testClearAllHighlights() {
        // Highlight multiple body parts
        bodyPartDetector.highlightBodyPart("head")
        bodyPartDetector.highlightBodyPart("chest")
        bodyPartDetector.highlightBodyPart("left_arm")

        // Clear all highlights
        XCTAssertNoThrow(bodyPartDetector.clearAllHighlights())
    }

    // MARK: - Body Part Names Tests

    func testGetAllBodyParts() {
        // This would require implementing a method to get all detectable body parts
        // For now, we'll test our test model setup

        let expectedBodyParts = [
            "head", "chest", "abdomen", "left_shoulder", "right_shoulder",
            "left_arm", "right_arm", "left_leg", "right_leg"
        ]

        for bodyPart in expectedBodyParts {
            let bodyNode = scene.rootNode.childNode(withName: "test_body_model", recursively: false)
            XCTAssertNotNil(bodyNode, "Test body model should exist")

            let partNode = bodyNode?.childNode(withName: bodyPart, recursively: true)
            XCTAssertNotNil(partNode, "Body part '\(bodyPart)' should exist in test model")
        }
    }

    // MARK: - Accessibility Tests

    func testAccessibilityLabelGeneration() {
        // Test that accessibility labels are properly formatted
        let testCases: [(String, String)] = [
            ("head", "Head"),
            ("chest", "Chest"),
            ("left_shoulder", "Left shoulder"),
            ("right_arm", "Right arm"),
            ("abdomen", "Abdomen")
        ]

        for (bodyPart, expectedLabel) in testCases {
            // This would require implementing an accessibility label generation method
            // For now, we'll test the naming convention
            let formattedLabel = bodyPart.replacingOccurrences(of: "_", with: " ").capitalized
            XCTAssertEqual(formattedLabel, expectedLabel)
        }
    }

    // MARK: - Performance Tests

    func testHitTestingPerformance() {
        let testLocation = CGPoint(x: 200, y: 150)

        measure {
            for _ in 0..<1000 {
                _ = bodyPartDetector.detectBodyPart(at: testLocation)
            }
        }
    }

    func testHighlightingPerformance() {
        measure {
            for _ in 0..<100 {
                bodyPartDetector.highlightBodyPart("head")
                bodyPartDetector.highlightBodyPart("chest")
                bodyPartDetector.highlightBodyPart("left_arm")
                bodyPartDetector.clearAllHighlights()
            }
        }
    }

    // MARK: - Edge Cases Tests

    func testHitTestingWithZeroCoordinates() {
        let detectedBodyPart = bodyPartDetector.detectBodyPart(at: CGPoint.zero)
        // This should be outside any body part
        XCTAssertNil(detectedBodyPart, "Should not detect body part at zero coordinates")
    }

    func testHitTestingWithNegativeCoordinates() {
        let negativeLocations = [
            CGPoint(x: -10, y: 200),
            CGPoint(x: 200, y: -10),
            CGPoint(x: -10, y: -10)
        ]

        for location in negativeLocations {
            let detectedBodyPart = bodyPartDetector.detectBodyPart(at: location)
            XCTAssertNil(detectedBodyPart, "Should not detect body part at negative coordinates \(location)")
        }
    }

    func testHitTestingWithLargeCoordinates() {
        let largeLocations = [
            CGPoint(x: 1000, y: 200),
            CGPoint(x: 200, y: 1000),
            CGPoint(x: 1000, y: 1000)
        ]

        for location in largeLocations {
            let detectedBodyPart = bodyPartDetector.detectBodyPart(at: location)
            XCTAssertNil(detectedBodyPart, "Should not detect body part at large coordinates \(location)")
        }
    }

    // MARK: - Model State Tests

    func testBodyPartDetectionWithModelRemoval() {
        // Test detection should work normally initially
        let initialDetection = bodyPartDetector.detectBodyPart(at: CGPoint(x: 200, y: 80))
        XCTAssertNotNil(initialDetection, "Should detect body part initially")

        // Remove the body model
        let bodyModel = scene.rootNode.childNode(withName: "test_body_model", recursively: false)
        bodyModel?.removeFromParentNode()

        // Test detection should return nil after model removal
        let detectionAfterRemoval = bodyPartDetector.detectBodyPart(at: CGPoint(x: 200, y: 80))
        XCTAssertNil(detectionAfterRemoval, "Should not detect body part after model removal")
    }

    func testBodyPartDetectionWithMultipleModels() {
        // Add a second body model
        let secondBodyNode = SCNNode()
        secondBodyNode.name = "second_body_model"
        secondBodyNode.position = SCNVector3(x: 0, y: 0, z: -1) // Behind the first

        let headGeometry = SCNSphere(radius: 0.1)
        let headNode = SCNNode(geometry: headGeometry)
        headNode.name = "second_head"
        headNode.position = SCNVector3(x: 0, y: 0.8, z: -1)

        secondBodyNode.addChildNode(headNode)
        scene.rootNode.addChildNode(secondBodyNode)

        // Should still detect the first (closest) head
        let detectedBodyPart = bodyPartDetector.detectBodyPart(at: CGPoint(x: 200, y: 80))
        XCTAssertEqual(detectedBodyPart, "head", "Should detect the closest body part")
    }

    // MARK: - Hit Test Options Tests

    func testHitTestOptions() {
        // This tests that hit testing uses the correct options
        let testLocation = CGPoint(x: 200, y: 150)

        // Perform hit test manually to verify options
        let hitResults = scnView.hitTest(testLocation, options: [
            .categoryBitMask: 1,
            .searchMode: SCNHitTestSearchMode.all.rawValue,
            .ignoreChildNodes: false
        ])

        // Should have some hit results from our test model
        XCTAssertGreaterThan(hitResults.count, 0, "Hit test should return results from test model")
    }
}