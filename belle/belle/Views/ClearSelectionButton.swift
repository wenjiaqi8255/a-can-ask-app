//
//  ClearSelectionButton.swift
//  belle
//
//  Created by Claude on 2026/01/29.
//

import SwiftUI

struct ClearSelectionButton: View {

    let hasSelection: Bool
    let onClear: () -> Void

    var body: some View {
        Button(action: {
            onClear()
        }) {
            Image(systemName: "xmark.circle.fill")
                .font(.title2)
                .foregroundColor(hasSelection ? .red : .gray)
                .opacity(hasSelection ? 1.0 : 0.5)
        }
        .disabled(!hasSelection)
        .accessibilityLabel("Clear selection")
        .accessibilityHint("Clears the current body part selection")
    }
}

// MARK: - Preview

struct ClearSelectionButton_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            ClearSelectionButton(
                hasSelection: true,
                onClear: { print("Cleared") }
            )
            .padding()

            ClearSelectionButton(
                hasSelection: false,
                onClear: { print("Cleared") }
            )
            .padding()
        }
    }
}
