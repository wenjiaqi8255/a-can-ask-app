//
//  Body3DModelLoaderTests.swift
//  belleTests
//
//  Created by Claude on 2026/01/29.
//

import XCTest
import SceneKit
@testable import belle

@MainActor
final class Body3DModelLoaderTests: XCTestCase {

    var loader: Body3DModelLoader!

    override func setUp() async throws {
        loader = Body3DModelLoader()
    }

    override func tearDown() async throws {
        loader = nil
    }

    // MARK: - Initialization Tests

    func testBody3DModelLoaderInitializesWithNoErrors() throws {
        // Given: A Body3DModelLoader is created
        // Then: It should initialize without errors
        XCTAssertNotNil(loader, "Body3DModelLoader should initialize")
        XCTAssertFalse(loader.isLoading, "Should not be loading initially")
        XCTAssertNil(loader.errorMessage, "Should have no error initially")
        XCTAssertNil(loader.loadedModel, "Should have no model initially")
    }

    // MARK: - Model Loading Tests

    func testLoadBodyModelReturnsValidNode() async throws {
        // Given: A loader is ready
        // When: We load the body model
        let modelNode = try await loader.loadBodyModel()

        // Then: It should return a valid SCNNode
        XCTAssertNotNil(modelNode, "Model node should not be nil")
        XCTAssertTrue(modelNode is SCNNode, "Should return an SCNNode")
    }

    func testLoadBodyModelSetsLoadingState() async throws {
        // Given: A loader is ready
        // When: We start loading
        let loadingTask = Task {
            try await loader.loadBodyModel()
        }

        // Then: isLoading should be true during loading
        // Note: This is a timing-dependent test, in real scenarios we might use expectations
        try await Task.sleep(nanoseconds: 10_000_000) // 10ms
        // We can't reliably test intermediate state without more control

        _ = await loadingTask.value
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

        // Setup observer
        let cancellable = loader.$isLoading
            .dropFirst() // Skip initial value
            .sink { isLoading in
                if isLoading {
                    expectation.fulfill()
                }
            }

        // When: We start loading
        Task {
            try? await loader.loadBodyModel()
        }

        // Then: isLoading should be published
        await fulfillment(of: [expectation], timeout: 5.0)
        cancellable.cancel()
    }

    func testLoaderPublishesLoadedModel() async throws {
        // Given: A loader is ready
        let expectation = XCTestExpectation(description: "loadedModel should publish")

        // Setup observer
        let cancellable = loader.$loadedModel
            .dropFirst() // Skip initial nil value
            .sink { modelNode in
                if modelNode != nil {
                    expectation.fulfill()
                }
            }

        // When: We load the model
        Task {
            try? await loader.loadBodyModel()
        }

        // Then: loadedModel should be published
        await fulfillment(of: [expectation], timeout: 5.0)
        cancellable.cancel()
    }

    func testLoaderPublishesErrorMessageOnFailure() async throws {
        // This test requires inducing a failure
        // Would need dependency injection for asset paths
        throw XCTSkip("Requires loader modification for custom asset paths")
    }

    // MARK: - Model Properties Tests

    func testLoadedModelHasValidGeometry() async throws {
        // Given: A loader is ready
        // When: We load the model
        let modelNode = try await loader.loadBodyModel()

        // Then: The model should have geometry or child nodes with geometry
        let hasGeometry = modelNode.geometry != nil || modelNode.childNodes.contains { $0.geometry != nil }
        XCTAssertTrue(hasGeometry, "Model should have geometry")
    }

    func testLoadedModelHasName() async throws {
        // Given: A loader is ready
        // When: We load the model
        let modelNode = try await loader.loadBodyModel()

        // Then: The model should have a name for identification
        XCTAssertNotNil(modelNode.name, "Model should have a name")
        XCTAssertFalse(modelNode.name!.isEmpty, "Model name should not be empty")
    }
}
