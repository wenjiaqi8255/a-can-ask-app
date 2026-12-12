//
//  BodyPartSelectionViewModel.swift
//  belle
//
//  Created by Claude on 2026/01/29.
//

import Foundation
import Combine

@MainActor
class BodyPartSelectionViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published var selectedBodyPart: BodyPart?
    @Published var hasSelection: Bool = false
    @Published var selectionHistory: [BodyPart] = []
    @Published var errorMessage: String?

    // MARK: - Private Properties

    private let taxonomy: BodyPartTaxonomy
    private let persistenceKey = "com.belle.bodypart.selection"
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    init(taxonomy: BodyPartTaxonomy) {
        self.taxonomy = taxonomy
        setupBindings()
        loadPersistedSelection()
    }

    convenience init() {
        self.init(taxonomy: .shared)
    }

    // MARK: - Selection Methods

    func selectBodyPart(_ bodyPartID: String) async {
        // Validate the body part ID
        guard taxonomy.isValidBodyPartID(bodyPartID) else {
            errorMessage = "Invalid body part: \(bodyPartID)"
            return
        }

        // Find the body part
        guard let bodyPart = taxonomy.bodyPart(forID: bodyPartID) else {
            errorMessage = "Body part not found: \(bodyPartID)"
            return
        }

        // Update selection
        selectedBodyPart = bodyPart
        hasSelection = true

        // Add to history
        addToHistory(bodyPart)

        // Clear any error
        errorMessage = nil
    }

    func clearSelection() async {
        selectedBodyPart = nil
        hasSelection = false
        errorMessage = nil
    }

    // MARK: - Undo Methods

    func undo() async {
        guard selectionHistory.count > 1 else {
            // No previous selection to revert to
            return
        }

        // Remove current selection from history
        selectionHistory.removeLast()

        // Get previous selection
        if let previousSelection = selectionHistory.last {
            selectedBodyPart = previousSelection
            hasSelection = true
        } else {
            selectedBodyPart = nil
            hasSelection = false
        }
    }

    // MARK: - Related Parts

    func relatedParts(for bodyPartID: String) -> [BodyPart]? {
        return taxonomy.relatedParts(forID: bodyPartID)
    }

    func bodyPartsInRegion(_ region: BodyPartRegion) -> [BodyPart] {
        return taxonomy.bodyParts(inRegion: region)
    }

    // MARK: - Private Methods

    private func addToHistory(_ bodyPart: BodyPart) {
        // Avoid duplicate consecutive selections
        if let last = selectionHistory.last, last.id == bodyPart.id {
            return
        }

        selectionHistory.append(bodyPart)

        // Limit history size
        if selectionHistory.count > 50 {
            selectionHistory.removeFirst(selectionHistory.count - 50)
        }
    }

    private func setupBindings() {
        // Update hasSelection when selectedBodyPart changes
        $selectedBodyPart
            .map { $0 != nil }
            .assign(to: &$hasSelection)
    }

    private func loadPersistedSelection() {
        // TODO: Implement UserDefaults persistence
        // For now, start with no selection
    }

    private func persistSelection() {
        // TODO: Implement UserDefaults persistence
        // Save selectedBodyPart?.id to UserDefaults
    }
}

// MARK: - Supporting Types

extension BodyPartSelectionViewModel {

    /// Check if a body part can be selected
    func canSelectBodyPart(_ bodyPartID: String) -> Bool {
        return taxonomy.isValidBodyPartID(bodyPartID)
    }

    /// Get display name for a body part
    func displayName(for bodyPartID: String) -> String? {
        guard let bodyPart = taxonomy.bodyPart(forID: bodyPartID) else {
            return nil
        }
        return bodyPart.localizedDescription
    }
}
