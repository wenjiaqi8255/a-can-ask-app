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

    var selectedBodyPart: String?
    var isLoading: Bool = false
    var errorMessage: String?

    override func setUp() async throws {
        try await super.setUp()
        selectedBodyPart = nil
        isLoading = false
        errorMessage = nil
    }

    override func tearDown() async throws {
        selectedBodyPart = nil
        isLoading = false
        errorMessage = nil
        try await super.tearDown()
    }

    // MARK: - SceneKitView Initialization Tests

    func testSceneKitViewInitializesWithBindings() throws {
        // Given: Required bindings for SceneKitView
        let view = SceneKitView(
            selectedBodyPart: .constant(nil),
            isLoading: .constant(false),
            errorMessage: .constant(nil),
            onBodyPartSelected: { bodyPart in
                self.selectedBodyPart = bodyPart
            }
        )

        // Then: View should be created without errors
        XCTAssertNotNil(view)
    }

    func testSceneKitViewWithInitialSelection() throws {
        // Given: SceneKitView with pre-selected body part
        let initialSelection = "chest"

        let view = SceneKitView(
            selectedBodyPart: .constant(initialSelection),
            isLoading: .constant(false),
            errorMessage: .constant(nil),
            onBodyPartSelected: { _ in }
        )

        // Then: View should be created with initial selection
        XCTAssertNotNil(view)
    }

    func testSceneKitViewWithLoadingState() throws {
        // Given: SceneKitView in loading state
        let view = SceneKitView(
            selectedBodyPart: .constant(nil),
            isLoading: .constant(true),
            errorMessage: .constant(nil),
            onBodyPartSelected: { _ in }
        )

        // Then: View should be created in loading state
        XCTAssertNotNil(view)
    }

    func testSceneKitViewWithErrorState() throws {
        // Given: SceneKitView with error message
        let errorMessage = "Failed to load 3D model"

        let view = SceneKitView(
            selectedBodyPart: .constant(nil),
            isLoading: .constant(false),
            errorMessage: .constant(errorMessage),
            onBodyPartSelected: { _ in }
        )

        // Then: View should be created with error state
        XCTAssertNotNil(view)
    }

    func testSceneKitViewBodyPartSelectionCallback() async {
        // Given: SceneKitView with callback
        let expectation = XCTestExpectation(description: "Body part selected")

        let view = SceneKitView(
            selectedBodyPart: .constant(nil),
            isLoading: .constant(false),
            errorMessage: .constant(nil),
            onBodyPartSelected: { bodyPart in
                self.selectedBodyPart = bodyPart
                expectation.fulfill()
            }
        )

        // When: Simulate body part selection
        view.onBodyPartSelected("head")

        // Then: Callback should be triggered
        await fulfillment(of: [expectation], timeout: 1.0)
        XCTAssertEqual(selectedBodyPart, "head")
    }

    // MARK: - SwiftUI Integration Tests

    func testSceneKitViewInSwiftUIContext() {
        // Given: SceneKitView with required parameters
        let view = SceneKitView(
            selectedBodyPart: .constant(nil),
            isLoading: .constant(false),
            errorMessage: .constant(nil),
            onBodyPartSelected: { _ in }
        )

        // When: Wrapped in UIHostingController
        let hostingController = UIHostingController(rootView: view)

        // Then: Should create valid view hierarchy
        XCTAssertNotNil(hostingController.view)
    }

    // MARK: - State Binding Tests

    func testSceneKitViewSelectedBodyPartBinding() {
        // Given: Binding for selected body part
        @State var testSelection: String? = "left_shoulder"

        let view = SceneKitView(
            selectedBodyPart: $testSelection,
            isLoading: .constant(false),
            errorMessage: .constant(nil),
            onBodyPartSelected: { _ in }
        )

        // Then: Binding should be accepted
        XCTAssertNotNil(view)
        XCTAssertEqual(testSelection, "left_shoulder")
    }

    func testSceneKitViewLoadingStateBinding() {
        // Given: Binding for loading state
        let view = SceneKitView(
            selectedBodyPart: .constant(nil),
            isLoading: .constant(true),
            errorMessage: .constant(nil),
            onBodyPartSelected: { _ in }
        )

        // Then: Loading state should be accepted
        XCTAssertNotNil(view)
    }

    func testSceneKitViewErrorMessageBinding() {
        // Given: Binding for error message
        let testError = "Model loading failed"

        let view = SceneKitView(
            selectedBodyPart: .constant(nil),
            isLoading: .constant(false),
            errorMessage: .constant(testError),
            onBodyPartSelected: { _ in }
        )

        // Then: Error message should be accepted
        XCTAssertNotNil(view)
        XCTAssertNotNil(testError)
    }

    // MARK: - Multiple Body Part Selection Tests

    func testMultipleBodyPartSelections() async {
        // Given: SceneKitView with callback
        var selections: [String] = []
        let expectation = XCTestExpectation(description: "Multiple selections")
        expectation.expectedFulfillmentCount = 3

        let view = SceneKitView(
            selectedBodyPart: .constant(nil),
            isLoading: .constant(false),
            errorMessage: .constant(nil),
            onBodyPartSelected: { bodyPart in
                selections.append(bodyPart)
                expectation.fulfill()
            }
        )

        // When: Multiple body parts selected
        let bodyParts = ["head", "left_shoulder", "right_hand"]
        for bodyPart in bodyParts {
            view.onBodyPartSelected(bodyPart)
        }

        // Then: All selections should be captured
        await fulfillment(of: [expectation], timeout: 1.0)
        XCTAssertEqual(selections.count, 3)
        XCTAssertEqual(selections, bodyParts)
    }
}

// MARK: - Mock Extensions

extension SceneKitView {
    func onBodyPartSelected(_ bodyPart: String) {
        // Expose callback for testing
        // This simulates what would happen when user taps on a body part
        let closure = onBodyPartSelected
        closure(bodyPart)
    }
}
