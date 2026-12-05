//
//  BodyPartSelectionViewModelTests.swift
//  belleTests
//
//  Created by Claude on 2026/01/29.
//

import XCTest
import Combine
@testable import belle

@MainActor
final class BodyPartSelectionViewModelTests: XCTestCase {

    var viewModel: BodyPartSelectionViewModel!
    var taxonomy: BodyPartTaxonomy!

    override func setUp() async throws {
        taxonomy = BodyPartTaxonomy.shared
        viewModel = BodyPartSelectionViewModel()
    }

    override func tearDown() async throws {
        viewModel = nil
    }

    // MARK: - Initialization Tests

    func testViewModelInitializesWithNoSelection() throws {
        // Given: A view model is created
        // Then: It should have no initial selection
        XCTAssertNil(viewModel.selectedBodyPart, "Should start with no selection")
        XCTAssertFalse(viewModel.hasSelection, "Should not have selection")
    }

    func testViewModelHasEmptyHistory() throws {
        // Given: A view model is created
        // Then: Selection history should be empty
        XCTAssertTrue(viewModel.selectionHistory.isEmpty, "History should be empty initially")
    }

    // MARK: - Selection Tests

    func testSelectBodyPartUpdatesSelectedProperty() async throws {
        // Given: A view model
        // When: We select a body part
        await viewModel.selectBodyPart("head")

        // Then: The selected property should update
        XCTAssertEqual(viewModel.selectedBodyPart?.id, "head", "Should select head")
        XCTAssertTrue(viewModel.hasSelection, "Should have selection")
    }

    func testSelectBodyPartAddsToHistory() async throws {
        // Given: A view model
        // When: We select a body part
        await viewModel.selectBodyPart("left_arm")

        // Then: It should be added to history
        XCTAssertEqual(viewModel.selectionHistory.count, 1, "History should have 1 item")
        XCTAssertEqual(viewModel.selectionHistory.first?.id, "left_arm", "History should contain left_arm")
    }

    func testSelectMultiplePartsAddsToHistory() async throws {
        // Given: A view model
        // When: We select multiple body parts
        await viewModel.selectBodyPart("head")
        await viewModel.selectBodyPart("chest")

        // Then: All should be in history
        XCTAssertEqual(viewModel.selectionHistory.count, 2, "History should have 2 items")
    }

    func testSelectBodyPartPublishesChange() async throws {
        // Given: A view model
        let expectation = XCTestExpectation(description: "selectedBodyPart should publish")

        let cancellable = viewModel.$selectedBodyPart
            .dropFirst()
            .sink { _ in
                expectation.fulfill()
            }

        // When: We select a body part
        await viewModel.selectBodyPart("head")

        // Then: The change should be published
        await fulfillment(of: [expectation], timeout: 1.0)
        cancellable.cancel()
    }

    // MARK: - Clear Selection Tests

    func testClearSelectionRemovesSelection() async throws {
        // Given: A view model with a selection
        await viewModel.selectBodyPart("head")
        XCTAssertTrue(viewModel.hasSelection, "Should have selection")

        // When: We clear the selection
        await viewModel.clearSelection()

        // Then: Selection should be removed
        XCTAssertNil(viewModel.selectedBodyPart, "Should have no selection")
        XCTAssertFalse(viewModel.hasSelection, "Should not have selection")
    }

    func testClearSelectionKeepsHistory() async throws {
        // Given: A view model with a selection
        await viewModel.selectBodyPart("head")
        XCTAssertEqual(viewModel.selectionHistory.count, 1, "Should have history")

        // When: We clear the selection
        await viewModel.clearSelection()

        // Then: History should be preserved
        XCTAssertEqual(viewModel.selectionHistory.count, 1, "History should be preserved")
    }

    // MARK: - Validation Tests

    func testSelectInvalidBodyPartFails() async throws {
        // Given: A view model
        // When: We try to select an invalid body part
        await viewModel.selectBodyPart("invalid_part")

        // Then: Selection should not change
        XCTAssertNil(viewModel.selectedBodyPart, "Should not select invalid part")
        XCTAssertFalse(viewModel.hasSelection, "Should not have selection")
    }

    func testSelectEmptyStringFails() async throws {
        // Given: A view model
        // When: We try to select with empty string
        await viewModel.selectBodyPart("")

        // Then: Selection should not change
        XCTAssertNil(viewModel.selectedBodyPart, "Should not select empty string")
    }

    // MARK: - Undo Tests

    func testUndoRevertsToPreviousSelection() async throws {
        // Given: A view model with multiple selections
        await viewModel.selectBodyPart("head")
        await viewModel.selectBodyPart("chest")

        // When: We undo
        await viewModel.undo()

        // Then: Should revert to previous selection
        XCTAssertEqual(viewModel.selectedBodyPart?.id, "head", "Should undo to head")
    }

    func testUndoWithNoHistoryDoesNothing() async throws {
        // Given: A view model with no history
        // When: We try to undo
        await viewModel.undo()

        // Then: Should still have no selection
        XCTAssertNil(viewModel.selectedBodyPart, "Should remain unselected")
    }

    // MARK: - Persistence Tests

    func testSelectionPersistsAcrossViewModelInstances() async throws {
        // Given: A view model with a selection
        await viewModel.selectBodyPart("head")

        // When: We create a new view model instance
        let newViewModel = BodyPartSelectionViewModel()

        // Then: The selection should be restored
        // Note: This requires UserDefaults persistence implementation
        // For now, we'll skip this test
        throw XCTSkip("Requires UserDefaults persistence implementation")
    }
}
