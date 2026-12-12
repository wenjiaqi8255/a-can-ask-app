//
//  Body3DModelLoaderTests.swift
//  belleTests
//
//  Created by Claude on 2026/01/29.
//

import XCTest
import SceneKit
import Combine
@testable import belle

final class Body3DModelLoaderTests: XCTestCase {

    var loader: Body3DModelLoader!

    override func setUp() async throws {
        await MainActor.run {
            loader = Body3DModelLoader()
            loader.isTestingMode = true  // Enable testing mode to bypass compatibility checks
        }
    }

    override func tearDown() async throws {
        await MainActor.run {
            loader = nil
        }
    }

    // MARK: - Helper Methods

    @MainActor
    func testOnMainActor<T>(_ operation: () throws -> T) rethrows -> T {
        return try operation()
    }

    // MARK: - Initialization Tests

    func testBody3DModelLoaderInitializesWithNoErrors() async throws {
        // Given: A Body3DModelLoader is created
        // Then: It should initialize without errors
        await MainActor.run {
            XCTAssertNotNil(loader, "Body3DModelLoader should initialize")
            XCTAssertFalse(loader.isLoading, "Should not be loading initially")
            XCTAssertNil(loader.errorMessage, "Should have no error initially")
            XCTAssertNil(loader.loadedModel, "Should have no model initially")
        }
    }

    // MARK: - Model Loading Tests

    func testLoadBodyModelReturnsValidNode() async throws {
        // Given: A loader is ready
        print("🔍 TEST: Starting testLoadBodyModelReturnsValidNode")
        print("🔍 Loader initialized: \(loader != nil)")

        // When: We load the body model with fallback strategy
        // Note: Use fallback to ensure test doesn't timeout waiting for assets
        print("🔍 Attempting to load model with fallback strategy...")
        let modelNode = try await loader.loadBodyModel(preferredStrategy: .fallback)
        print("✅ Model loaded successfully")
        print("🔍 Model node type: \(type(of: modelNode))")
        print("🔍 Model node name: \(modelNode.name ?? "nil")")
        print("🔍 Model geometry: \(modelNode.geometry != nil)")
        print("🔍 Model child nodes: \(modelNode.childNodes.count)")

        // Then: It should return a valid SCNNode
        XCTAssertNotNil(modelNode, "Model node should not be nil")
        XCTAssertTrue(modelNode is SCNNode, "Should return an SCNNode")
        XCTAssertEqual(modelNode.name, "fallback_body_model", "Should use fallback model")
    }

    func testLoadBodyModelSetsLoadingState() async throws {
        // Given: A loader is ready
        // When: We start loading and let it complete
        try await loader.loadBodyModel(preferredStrategy: .fallback)

        // Wait for async operations to complete
        try await Task.sleep(nanoseconds: 100_000_000) // 100ms

        // Then: isLoading should be false after completion
        await MainActor.run {
            XCTAssertFalse(loader.isLoading, "Should not be loading after completion")
            XCTAssertNotNil(loader.loadedModel, "Should have loaded model")
            XCTAssertNil(loader.errorMessage, "Should have no errors")
        }
    }

    func testLoadBodyModelHandlesMissingAssetError() async throws {
        // Given: A loader that cannot find the asset
        // This would require modifying the loader to accept a custom asset path
        // For now, we'll skip this test
        throw XCTSkip("Requires loader modification for custom asset paths")
    }

    func testLoadBodyModelSetsErrorMessageOnFailure() async throws {
        // Given: A loader configured with invalid asset
        // When: Loading fails
        // Then: errorMessage should be set
        // This test would require dependency injection for asset paths
        throw XCTSkip("Requires loader modification for custom asset paths")
    }

    // MARK: - Published Properties Tests

    func testLoaderPublishesIsLoadingState() async throws {
        // Given: A loader is ready
        let expectation = XCTestExpectation(description: "isLoading should publish")
        expectation.expectedFulfillmentCount = 2  // Once for true, once for false

        // Setup observer
        let cancellable = await MainActor.run {
            loader.$isLoading
                .sink { isLoading in
                    expectation.fulfill()
                }
        }

        // When: We load the model with fallback strategy
        try await loader.loadBodyModel(preferredStrategy: .fallback)

        // Wait for async operations to complete
        try await Task.sleep(nanoseconds: 100_000_000) // 100ms

        // Then: isLoading should publish changes (true then false)
        await fulfillment(of: [expectation], timeout: 5.0)
        cancellable.cancel()

        // Verify final state
        await MainActor.run {
            XCTAssertFalse(loader.isLoading, "Should not be loading after completion")
        }
    }

    func testLoaderPublishesLoadedModel() async throws {
        // Given: A loader is ready
        let expectation = XCTestExpectation(description: "loadedModel should publish")

        // Setup observer
        let cancellable = await MainActor.run {
            loader.$loadedModel
                .dropFirst() // Skip initial nil value
                .sink { modelNode in
                    if modelNode != nil {
                        expectation.fulfill()
                    }
                }
        }

        // When: We load the model with fallback strategy
        try await loader.loadBodyModel(preferredStrategy: .fallback)

        // Wait for async operations to complete
        try await Task.sleep(nanoseconds: 100_000_000) // 100ms

        // Then: loadedModel should be published
        await fulfillment(of: [expectation], timeout: 5.0)
        cancellable.cancel()

        // Verify the model was actually loaded
        await MainActor.run {
            XCTAssertNotNil(loader.loadedModel, "Model should be loaded")
        }
    }

    func testLoaderPublishesErrorMessageOnFailure() async throws {
        // This test requires inducing a failure
        // Would need dependency injection for asset paths
        throw XCTSkip("Requires loader modification for custom asset paths")
    }

    // MARK: - Model Properties Tests

    func testLoadedModelHasValidGeometry() async throws {
        // Given: A loader is ready
        // When: We load the model with fallback strategy
        let modelNode = try await loader.loadBodyModel(preferredStrategy: .fallback)

        // Then: The model should have geometry or child nodes with geometry
        let hasGeometry = modelNode.geometry != nil || modelNode.childNodes.contains { $0.geometry != nil }
        XCTAssertTrue(hasGeometry, "Model should have geometry")
    }

    func testLoadedModelHasName() async throws {
        // Given: A loader is ready
        // When: We load the model with fallback strategy
        let modelNode = try await loader.loadBodyModel(preferredStrategy: .fallback)

        // Then: The model should have a name for identification
        XCTAssertNotNil(modelNode.name, "Model should have a name")
        XCTAssertFalse(modelNode.name!.isEmpty, "Model name should not be empty")
    }
}
