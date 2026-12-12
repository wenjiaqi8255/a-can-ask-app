//
//  Body3DInteractionDiagnosticTests.swift
//  belleTests
//
//  Diagnostic test to understand actual hit testing behavior
//

import XCTest
@testable import belle
import SceneKit
import UIKit

@MainActor
final class Body3DInteractionDiagnosticTests: XCTestCase {

    var scnView: SCNView!
    var bodyPartDetector: BodyPartDetector!
    var scene: SCNScene!

    override func setUp() async throws {
        try await super.setUp()

        // Set up SceneKit view
        scnView = SCNView(frame: CGRect(x: 0, y: 0, width: 400, height: 400))
        scene = SCNScene()
        scnView.scene = scene

        // Create a test body model with detection regions
        createTestBodyModel()

        // Allow scene to render
        try await Task.sleep(nanoseconds: 100_000_000) // 100ms for better rendering

        // Initialize body part detector
        bodyPartDetector = BodyPartDetector(sceneView: scnView)
    }

    override func tearDown() async throws {
        bodyPartDetector = nil
        scnView = nil
        scene = nil
        try await super.tearDown()
    }

    private func createTestBodyModel() {
        let bodyNode = SCNNode()
        bodyNode.name = "test_body_model"

        // Add body part detection regions with EXACT same coordinates as Body3DModelLoader
        let bodyParts: [(name: String, position: SCNVector3, size: SCNVector3)] = [
            ("torso", SCNVector3(0, 0.2, 0), SCNVector3(0.5, 0.8, 0.5)),
            ("head", SCNVector3(0, 0.8, 0), SCNVector3(0.24, 0.24, 0.24)),
            ("left_arm", SCNVector3(-0.4, 0.3, 0), SCNVector3(0.12, 0.6, 0.12)),
            ("right_arm", SCNVector3(0.4, 0.3, 0), SCNVector3(0.12, 0.6, 0.12)),
            ("left_leg", SCNVector3(-0.15, -0.5, 0), SCNVector3(0.16, 0.8, 0.16)),
            ("right_leg", SCNVector3(0.15, -0.5, 0), SCNVector3(0.16, 0.8, 0.16))
        ]

        for bodyPart in bodyParts {
            let boxGeometry = SCNBox(
                width: CGFloat(bodyPart.size.x),
                height: CGFloat(bodyPart.size.y),
                length: CGFloat(bodyPart.size.z),
                chamferRadius: 0.02
            )
            let regionNode = SCNNode(geometry: boxGeometry)

            // Make regions visible for debugging
            let material = SCNMaterial()
            material.diffuse.contents = UIColor.systemBlue.withAlphaComponent(0.3)
            material.transparency = 0.5
            boxGeometry.materials = [material]

            regionNode.position = bodyPart.position
            regionNode.name = bodyPart.name

            bodyNode.addChildNode(regionNode)
        }

        scene.rootNode.addChildNode(bodyNode)
    }

    /// Diagnostic test to map out actual hit testing behavior
    func testDiagnoseHitTesting() {
        print("\n" + String(repeating: "=", count: 80))
        print("HIT TESTING DIAGNOSTIC")
        print(String(repeating: "=", count: 80))

        // Test a grid of points
        let gridSize = 10
        let viewWidth = 400
        let viewHeight = 400

        print("\nScanning \(gridSize)x\(gridSize) grid...")
        print("View size: \(viewWidth)x\(viewHeight)")
        print(String(repeating: "-", count: 80))

        var resultsByBodyPart: [String: [(x: Int, y: Int)]] = [:]

        for i in 0..<gridSize {
            for j in 0..<gridSize {
                let x = (viewWidth / gridSize) * i + (viewWidth / (gridSize * 2))
                let y = (viewHeight / gridSize) * j + (viewHeight / (gridSize * 2))
                let location = CGPoint(x: x, y: y)

                if let bodyPart = bodyPartDetector.detectBodyPart(at: location) {
                    if resultsByBodyPart[bodyPart] == nil {
                        resultsByBodyPart[bodyPart] = []
                    }
                    resultsByBodyPart[bodyPart]?.append((x: x, y: y))
                }
            }
        }

        // Print results
        for (bodyPart, points) in resultsByBodyPart.sorted(by: { $0.key < $1.key }) {
            print("\n\(bodyPart.uppercased()): \(points.count) hits")
            if !points.isEmpty {
                let xs = points.map { $0.x }
                let ys = points.map { $0.y }
                print("  X range: \(xs.min()!) - \(xs.max()!)")
                print("  Y range: \(ys.min()!) - \(ys.max()!)")
                print("  Sample points: \(points.prefix(5).map { "(\($0.x),\($0.y))" }.joined(separator: ", "))")
            }
        }

        print(String(repeating: "=", count: 80) + "\n")

        // This test always passes - it's just for diagnostics
        XCTAssertNotNil(bodyPartDetector, "Detector should be initialized")
    }

    /// Test specific points to find working coordinates
    func testFindWorkingCoordinates() {
        print("\n" + String(repeating: "=", count: 80))
        print("FINDING WORKING COORDINATES")
        print(String(repeating: "=", count: 80))

        // Test around center of view (should hit torso)
        let centerTests: [(Int, Int)] = [
            (200, 200), (200, 220), (200, 240),
            (180, 200), (220, 200),
            (200, 180), (200, 260)
        ]

        print("\nTesting center area (expected: torso):")
        for (x, y) in centerTests {
            let result = bodyPartDetector.detectBodyPart(at: CGPoint(x: x, y: y))
            print("  (\(x), \(y)): \(result ?? "nil")")
        }

        // Test top area (should hit head)
        let topTests: [(Int, Int)] = [
            (200, 80), (200, 100), (200, 120),
            (180, 100), (220, 100),
            (200, 60), (200, 140)
        ]

        print("\nTesting top area (expected: head):")
        for (x, y) in topTests {
            let result = bodyPartDetector.detectBodyPart(at: CGPoint(x: x, y: y))
            print("  (\(x), \(y)): \(result ?? "nil")")
        }

        // Test left side (should hit left_arm)
        let leftTests: [(Int, Int)] = [
            (80, 200), (100, 200), (120, 200),
            (100, 180), (100, 220),
            (60, 200), (140, 200)
        ]

        print("\nTesting left side (expected: left_arm):")
        for (x, y) in leftTests {
            let result = bodyPartDetector.detectBodyPart(at: CGPoint(x: x, y: y))
            print("  (\(x), \(y)): \(result ?? "nil")")
        }

        // Test right side (should hit right_arm)
        let rightTests: [(Int, Int)] = [
            (280, 200), (300, 200), (320, 200),
            (300, 180), (300, 220),
            (260, 200), (340, 200)
        ]

        print("\nTesting right side (expected: right_arm):")
        for (x, y) in rightTests {
            let result = bodyPartDetector.detectBodyPart(at: CGPoint(x: x, y: y))
            print("  (\(x), \(y)): \(result ?? "nil")")
        }

        // Test bottom area (should hit legs)
        let bottomTests: [(Int, Int)] = [
            (170, 320), (230, 320),
            (170, 340), (230, 340),
            (170, 360), (230, 360)
        ]

        print("\nTesting bottom area (expected: left_leg, right_leg):")
        for (x, y) in bottomTests {
            let result = bodyPartDetector.detectBodyPart(at: CGPoint(x: x, y: y))
            print("  (\(x), \(y)): \(result ?? "nil")")
        }

        print(String(repeating: "=", count: 80) + "\n")

        // This test always passes - it's just for diagnostics
        XCTAssertTrue(true, "Diagnostic test completed")
    }
}
