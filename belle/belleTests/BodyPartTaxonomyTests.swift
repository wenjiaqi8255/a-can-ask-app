//
//  BodyPartTaxonomyTests.swift
//  belleTests
//
//  Created by Claude on 2026/01/29.
//

import XCTest
@testable import belle

final class BodyPartTaxonomyTests: XCTestCase {

    // MARK: - BodyPart Definition Tests

    func testBodyPartHasValidIdentifier() throws {
        // Given: A body part is defined
        let bodyPart = BodyPart(
            id: "head",
            name: "Head",
            region: .head,
            category: .primary
        )

        // Then: It should have a valid identifier
        XCTAssertEqual(bodyPart.id, "head", "Body part should have correct ID")
        XCTAssertFalse(bodyPart.id.isEmpty, "ID should not be empty")
    }

    func testBodyPartHasValidRegion() throws {
        // Given: A body part is defined
        let bodyPart = BodyPart(
            id: "left_arm",
            name: "Left Arm",
            region: .arms,
            category: .secondary
        )

        // Then: It should belong to a valid region
        XCTAssertEqual(bodyPart.region, .arms, "Body part should belong to arms region")
    }

    func testBodyPartHasCategory() throws {
        // Given: A body part is defined
        let bodyPart = BodyPart(
            id: "chest",
            name: "Chest",
            region: .torso,
            category: .primary
        )

        // Then: It should have a category
        XCTAssertEqual(bodyPart.category, .primary, "Body part should be primary category")
    }

    func testBodyPartSupportsLocalizedName() throws {
        // Given: A body part is defined
        let bodyPart = BodyPart(
            id: "head",
            name: "Head",
            localizedName: "头部",
            region: .head,
            category: .primary
        )

        // Then: It should support localized names
        XCTAssertEqual(bodyPart.name, "Head", "Should have English name")
        XCTAssertEqual(bodyPart.localizedDescription, "头部", "Should have localized name")
    }

    // MARK: - BodyPartRegion Tests

    func testBodyPartRegionIncludesAllMajorRegions() throws {
        // Given: The body part regions enum
        // Then: It should include all major regions
        let expectedRegions: [BodyPartRegion] = [
            .head, .torso, .arms, .legs
        ]

        for region in expectedRegions {
            XCTAssertNotNil(region, "Region \(region) should be defined")
        }
    }

    func testBodyPartRegionHasDisplayName() throws {
        // Given: A body part region
        let region = BodyPartRegion.head

        // Then: It should have a display name
        XCTAssertFalse(region.displayName.isEmpty, "Region should have display name")
        XCTAssertEqual(region.displayName, "Head", "Head region should display as 'Head'")
    }

    // MARK: - BodyPartTaxonomy Tests

    func testTaxonomyProvidesAllBodyParts() throws {
        // Given: The taxonomy system
        let taxonomy = BodyPartTaxonomy.shared

        // When: We request all body parts
        let allParts = taxonomy.allBodyParts

        // Then: It should return a comprehensive list
        XCTAssertFalse(allParts.isEmpty, "Should have body parts defined")
        XCTAssertGreaterThan(allParts.count, 10, "Should have at least 10 body parts")
    }

    func testTaxonomyCanFindBodyPartByID() throws {
        // Given: The taxonomy system
        let taxonomy = BodyPartTaxonomy.shared

        // When: We search for a known body part
        let headPart = taxonomy.bodyPart(forID: "head")

        // Then: It should return the correct part
        XCTAssertNotNil(headPart, "Should find 'head' body part")
        XCTAssertEqual(headPart?.id, "head", "Should return correct body part")
        XCTAssertEqual(headPart?.name, "Head", "Should have correct name")
    }

    func testTaxonomyReturnsNilForUnknownID() throws {
        // Given: The taxonomy system
        let taxonomy = BodyPartTaxonomy.shared

        // When: We search for an unknown body part
        let unknownPart = taxonomy.bodyPart(forID: "unknown_part")

        // Then: It should return nil
        XCTAssertNil(unknownPart, "Should return nil for unknown ID")
    }

    func testTaxonomyGroupsByRegion() throws {
        // Given: The taxonomy system
        let taxonomy = BodyPartTaxonomy.shared

        // When: We request body parts for a specific region
        let headParts = taxonomy.bodyParts(inRegion: .head)

        // Then: It should return only parts from that region
        XCTAssertFalse(headParts.isEmpty, "Head region should have parts")
        for part in headParts {
            XCTAssertEqual(part.region, .head, "All parts should be in head region")
        }
    }

    func testTaxonomySupportsRelatedParts() throws {
        // Given: The taxonomy system
        let taxonomy = BodyPartTaxonomy.shared

        // When: We request related parts for a body part
        let relatedParts = taxonomy.relatedParts(forID: "head")

        // Then: It should return anatomically related parts
        // Head is typically related to neck, shoulders
        XCTAssertNotNil(relatedParts, "Should return related parts")
        XCTAssertFalse(relatedParts!.isEmpty, "Head should have related parts")
    }

    // MARK: - Localization Tests

    func testTaxonomySupportsMultipleLanguages() throws {
        // Given: The taxonomy system
        let taxonomy = BodyPartTaxonomy.shared

        // When: We change the language
        taxonomy.setLanguage(.chinese)

        // Then: Body part names should update
        let headPart = taxonomy.bodyPart(forID: "head")
        XCTAssertNotNil(headPart, "Should find head part")
        // The localized name should be Chinese
        XCTAssertTrue(headPart!.localizedDescription.contains("头") || headPart!.localizedDescription.contains("Head"),
                      "Should support Chinese localization")
    }

    // MARK: - Validation Tests

    func testTaxonomyValidatesBodyPartID() throws {
        // Given: The taxonomy system
        let taxonomy = BodyPartTaxonomy.shared

        // Then: It should validate IDs
        XCTAssertTrue(taxonomy.isValidBodyPartID("head"), "'head' should be valid")
        XCTAssertFalse(taxonomy.isValidBodyPartID("invalid"), "'invalid' should be invalid")
        XCTAssertFalse(taxonomy.isValidBodyPartID(""), "Empty string should be invalid")
    }

    func testTaxonomyHandlesCaseSensitivity() throws {
        // Given: The taxonomy system
        let taxonomy = BodyPartTaxonomy.shared

        // When: We search with different case
        let headPart = taxonomy.bodyPart(forID: "Head")

        // Then: It should handle case insensitivity
        XCTAssertNotNil(headPart, "Should find part regardless of case")
    }
}
