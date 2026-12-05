//
//  USDZModelInspectorTests.swift
//  belleTests
//
//  Created to inspect USDZ model node structure
//

import XCTest
import SceneKit
@testable import belle

final class USDZModelInspectorTests: XCTestCase {

    /// Test to inspect USDZ file node structure
    /// This helps us understand the naming convention used in the 3D model
    func testInspectUSDZFileNodeStructure() async throws {
        // Look for figure.usdz in test bundle or main bundle
        let bundle = Bundle(for: type(of: self))

        // Try multiple possible locations
        var modelURL: URL?

        // 1. Check if it's in the test bundle
        if let url = bundle.url(forResource: "figure", withExtension: "usdz") {
            modelURL = url
            print("✅ Found figure.usdz in test bundle: \(url.path)")
        }

        // 2. Check if it's in the main bundle
        if modelURL == nil, let url = Bundle.main.url(forResource: "figure", withExtension: "usdz") {
            modelURL = url
            print("✅ Found figure.usdz in main bundle: \(url.path)")
        }

        // 3. Check project root (for development)
        if modelURL == nil {
            let projectRoot = URL(fileURLWithPath: #file)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
            let directPath = projectRoot.appendingPathComponent("figure.usdz")

            if FileManager.default.fileExists(atPath: directPath.path) {
                modelURL = directPath
                print("✅ Found figure.usdz at project root: \(directPath.path)")
            }
        }

        // Skip test if USDZ file not found
        guard let url = modelURL else {
            print("⚠️ figure.usdz not found - skipping inspection test")
            print("ℹ️ To run this test:")
            print("   1. Add figure.usdz to the Xcode project")
            print("   2. Ensure it's added to the belle target")
            throw XCTSkip("figure.usdz not found in bundle")
        }

        // Load the scene
        let scene = try SCNScene(url: url, options: [
            .checkConsistency: true,
            .flattenScene: false
        ])

        print("\n" + String(repeating: "=", count: 60))
        print("USDZ MODEL NODE STRUCTURE INSPECTION")
        print(String(repeating: "=", count: 60))
        print("File: \(url.lastPathComponent)")
        print("Root node: \(scene.rootNode.name ?? "unnamed")")
        print("Total child nodes: \(scene.rootNode.childNodes.count)")
        print(String(repeating: "-", count: 60))

        // Recursively print all nodes
        printNodeHierarchy(scene.rootNode, indent: 0)

        print(String(repeating: "=", count: 60))
        print("\n")

        // Verify model loaded successfully
        XCTAssertFalse(scene.rootNode.childNodes.isEmpty, "Model should have at least one child node")

        // Collect all node names for mapping
        let allNodeNames = collectAllNodeNames(scene.rootNode)
        print("📋 All node names found: \(allNodeNames.sorted())")

        // Check if any nodes match our expected body part names
        let expectedParts = ["head", "torso", "neck", "chest", "abdomen", "back",
                            "left_arm", "right_arm", "left_leg", "right_leg",
                            "left_hand", "right_hand", "left_foot", "right_foot"]

        print("\n🎯 Checking for expected body part nodes:")
        var matchedParts: [String] = []
        var unmatchedParts: [String] = []

        for part in expectedParts {
            // Case-insensitive search
            let matchingNodes = allNodeNames.filter { $0.lowercased().contains(part.lowercased()) }
            if !matchingNodes.isEmpty {
                matchedParts.append(part)
                print("  ✅ \(part): found as \(matchingNodes.joined(separator: ", "))")
            } else {
                unmatchedParts.append(part)
                print("  ❌ \(part): NOT FOUND")
            }
        }

        print("\n📊 Summary:")
        print("  Matched: \(matchedParts.count)/\(expectedParts.count)")
        print("  Missing: \(unmatchedParts.joined(separator: ", "))")

        // This test is informational - it passes as long as we can load the model
        XCTAssertTrue(true, "USDZ inspection completed")
    }

    // MARK: - Helper Methods

    private func printNodeHierarchy(_ node: SCNNode, indent: Int) {
        let indentStr = String(repeating: "  ", count: indent)
        let nodeInfo = "\(node.name ?? "unnamed") [geometry: \(node.geometry != nil), children: \(node.childNodes.count)]"
        print("\(indentStr)├─ \(nodeInfo)")

        // Print geometry type if present
        if let geometry = node.geometry {
            let geoType = type(of: geometry).description()
            print("\(indentStr)│  └─ Geometry: \(geoType)")
        }

        // Recursively print children
        for child in node.childNodes {
            printNodeHierarchy(child, indent: indent + 1)
        }
    }

    private func collectAllNodeNames(_ node: SCNNode) -> [String] {
        var names: [String] = []
        if let name = node.name, !name.isEmpty {
            names.append(name)
        }
        for child in node.childNodes {
            names.append(contentsOf: collectAllNodeNames(child))
        }
        return names
    }
}
