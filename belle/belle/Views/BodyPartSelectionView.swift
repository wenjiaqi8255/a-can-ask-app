//
//  BodyPartSelectionView.swift
//  belle
//
//  Created by Claude on 2026/01/29.
//

import SwiftUI

struct BodyPartSelectionView: View {

    @StateObject private var viewModel = BodyPartSelectionViewModel()

    let onBodyPartSelected: (BodyPart) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // 3D Body View with selection
            SceneKitView(
                selectedBodyPart: Binding(
                    get: { viewModel.selectedBodyPart?.id },
                    set: { newValue in
                        if let newValue = newValue {
                            Task { await viewModel.selectBodyPart(newValue) }
                        } else {
                            Task { await viewModel.clearSelection() }
                        }
                    }
                ),
                isLoading: .constant(false),
                errorMessage: .constant(nil),
                onBodyPartSelected: { bodyPartID in
                    Task {
                        await viewModel.selectBodyPart(bodyPartID)
                        if let bodyPart = viewModel.selectedBodyPart {
                            onBodyPartSelected(bodyPart)
                        }
                    }
                }
            )
            .frame(height: 400)
            .accessibilityLabel("3D Body Model")
            .accessibilityHint("Tap on body parts to select them")

            // Selected body part info
            if let selectedPart = viewModel.selectedBodyPart {
                selectedBodyPartInfo(selectedPart)
                    .padding()
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            // Clear selection button
            HStack {
                Spacer()
                ClearSelectionButton(
                    hasSelection: viewModel.hasSelection,
                    onClear: {
                        Task {
                            await viewModel.clearSelection()
                        }
                    }
                )
                .padding()
            }
        }
        .onAppear {
            // Setup highlight system once scene is ready
            // Note: This would need to be passed from SceneKitView's coordinator
        }
    }

    private func selectedBodyPartInfo(_ bodyPart: BodyPart) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(bodyPart.localizedDescription)
                .font(.title2)
                .fontWeight(.semibold)

            Text(bodyPart.region.displayName)
                .font(.caption)
                .foregroundColor(.secondary)

            if let relatedParts = viewModel.relatedParts(for: bodyPart.id),
               !relatedParts.isEmpty {
                Text("Related: \(relatedParts.map { $0.localizedDescription }.joined(separator: ", "))")
                    .font(.caption)
                    .foregroundColor(.blue)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - Preview

struct BodyPartSelectionView_Previews: PreviewProvider {
    static var previews: some View {
        BodyPartSelectionView { bodyPart in
            print("Selected: \(bodyPart.id)")
        }
    }
}
