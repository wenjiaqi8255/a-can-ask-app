//
//  SceneKitViewTests.swift
//  belleTests
//
//  Created by Claude on 2026/01/29.
//

import XCTest
import SwiftUI
@testable import belle

@MainActor
final class SceneKitViewTests: XCTestCase {

    // MARK: - SceneKitView Initialization Tests

    func testSceneKitViewInitializesWithScene() throws {
        // Given: A SceneKitView is created
        let sceneKitView = SceneKitView()

        // Then: It should have a valid scene
        XCTAssertNotNil(sceneKitView.scene, "SceneKitView should have a scene")
    }

    func testSceneKitViewHasValidCameraNode() throws {
        // Given: A SceneKitView is created
        let sceneKitView = SceneKitView()

        // Then: The scene should have a camera node
        let cameraNode = sceneKitView.scene?.rootNode.childNode(withName: "camera", recursively: true)
        XCTAssertNotNil(cameraNode, "Scene should have a camera node named 'camera'")
    }

    func testSceneKitViewConfiguresAutoenablesDefaultLighting() throws {
        // Given: A SceneKitView is created
        let sceneKitView = SceneKitView()

        // Then: Auto lighting should be enabled for better visibility
        XCTAssertTrue(sceneKitView.autoenablesDefaultLighting, "Auto lighting should be enabled")
    }

    func testSceneKitViewAllowsCameraControl() throws {
        // Given: A SceneKitView is created
        let sceneKitView = SceneKitView()

        // Then: Camera control should be allowed for user interaction
        XCTAssertTrue(sceneKitView.allowsCameraControl, "Camera control should be enabled")
    }

    func testSceneKitViewHasBackgroundColor() throws {
        // Given: A SceneKitView is created
        let sceneKitView = SceneKitView()

        // Then: Background color should be set (clear or specific color)
        XCTAssertNotNil(sceneKitView.backgroundColor, "Background color should be configured")
    }
}
