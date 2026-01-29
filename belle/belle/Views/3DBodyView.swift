import SwiftUI
import SceneKit

struct Body3DView: View {
    @State private var selectedBodyPart: String?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingInstructions = false

    let onBodyPartSelected: (String) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header with instructions
            headerView

            // 3D Scene View
            if let errorMessage = errorMessage {
                errorView(errorMessage)
            } else {
                ZStack {
                    SceneKitView(
                        selectedBodyPart: $selectedBodyPart,
                        isLoading: $isLoading,
                        errorMessage: $errorMessage,
                        onBodyPartSelected: handleBodyPartSelection
                    )
                    .frame(height: 400)
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)

                    // Loading overlay
                    if isLoading {
                        loadingOverlay
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color(.systemBackground))
                            .cornerRadius(12)
                    }

                    // Selected body part indicator
                    if let selectedBodyPart = selectedBodyPart {
                        selectedBodyPartIndicator(selectedBodyPart)
                    }
                }
                .padding(.horizontal, 16)
            }

            // Footer with controls
            footerView
        }
        .background(Color(.systemGroupedBackground))
        .onAppear {
            showInstructionsFirstTime()
        }
        .alert("3D Model Error", isPresented: .constant(errorMessage != nil)) {
            Button("Retry") {
                retryLoading()
            }
            Button("Cancel", role: .cancel) {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "An unknown error occurred")
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Select Body Part")
                    .font(.title2)
                    .fontWeight(.semibold)

                Spacer()

                Button(action: { showingInstructions = true }) {
                    Image(systemName: "info.circle")
                        .foregroundColor(.blue)
                        .font(.title3)
                }
                .accessibilityLabel("Instructions")
            }
            .padding(.horizontal, 16)

            Text("Tap on the 3D model to identify where you're experiencing discomfort")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 16)
        }
        .padding(.top, 8)
    }

    // MARK: - Error View

    private func errorView(_ message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.orange)

            Text("3D Model Unavailable")
                .font(.title3)
                .fontWeight(.semibold)

            Text(message)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Retry Loading") {
                retryLoading()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal, 16)
    }

    // MARK: - Loading Overlay

    private var loadingOverlay: some View {
        VStack(spacing: 12) {
            ProgressView()
                .scaleEffect(1.2)

            Text("Loading 3D Model...")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(24)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
    }

    // MARK: - Selected Body Part Indicator

    private func selectedBodyPartIndicator(_ bodyPart: String) -> some View {
        VStack {
            Spacer()

            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.title3)

                Text(bodyPart.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.headline)
                    .foregroundColor(.primary)

                Spacer()

                Button("Clear") {
                    selectedBodyPart = nil
                }
                .font(.subheadline)
                .foregroundColor(.blue)
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
            .padding(.horizontal, 32)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Footer View

    private var footerView: some View {
        VStack(spacing: 16) {
            Divider()

            HStack {
                Button(action: resetView) {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Reset View")
                }
                .buttonStyle(.bordered)

                Spacer()

                if selectedBodyPart != nil {
                    Button(action: confirmSelection) {
                        Text("Confirm Selection")
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }

    // MARK: - Helper Methods

    private func handleBodyPartSelection(_ bodyPart: String) {
        selectedBodyPart = bodyPart

        // Provide haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()

        print("Body part selected: \(bodyPart)")
    }

    private func showInstructionsFirstTime() {
        // Show instructions only on first launch
        // This would typically use UserDefaults to track if instructions have been shown
        showingInstructions = true
    }

    private func retryLoading() {
        errorMessage = nil
        isLoading = true

        // Trigger a reload of the 3D model
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            isLoading = false
        }
    }

    private func resetView() {
        selectedBodyPart = nil
        errorMessage = nil
        // Reset camera and scene state would happen here
    }

    private func confirmSelection() {
        guard let selectedBodyPart = selectedBodyPart else { return }

        onBodyPartSelected(selectedBodyPart)

        // Provide confirmation feedback
        let notificationFeedback = UINotificationFeedbackGenerator()
        notificationFeedback.notificationOccurred(.success)
    }
}

// MARK: - Instructions Sheet

struct InstructionsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Getting Started
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Getting Started")
                            .font(.headline)
                            .fontWeight(.semibold)

                        Text("The 3D body model helps you identify where you're experiencing discomfort. Simply tap on different parts of the model to select them.")
                            .font(.body)
                            .foregroundColor(.secondary)
                    }

                    // Controls
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Controls")
                            .font(.headline)
                            .fontWeight(.semibold)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: "hand.tap")
                                    .foregroundColor(.blue)
                                    .frame(width: 24)
                                Text("Tap to select body parts")
                                    .font(.body)
                            }

                            HStack {
                                Image(systemName: "hand.draw")
                                    .foregroundColor(.blue)
                                    .frame(width: 24)
                                Text("Drag to rotate the model")
                                    .font(.body)
                            }

                            HStack {
                                Image(systemName: "plusminus.circle")
                                    .foregroundColor(.blue)
                                    .frame(width: 24)
                                Text("Pinch to zoom in/out")
                                    .font(.body)
                            }
                        }
                        .foregroundColor(.secondary)
                    }

                    // Tips
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Tips")
                            .font(.headline)
                            .fontWeight(.semibold)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("• Select the area where you feel the most discomfort")
                            Text("• Be as specific as possible for better tracking")
                            Text("• You can always edit your selection later")
                        }
                        .font(.body)
                        .foregroundColor(.secondary)
                    }
                }
                .padding()
            }
            .navigationTitle("How to Use")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Extensions

extension Body3DView {
    func instructionsSheet() -> some View {
        InstructionsSheet()
    }
}

// MARK: - Preview

struct Body3DView_Previews: PreviewProvider {
    static var previews: some View {
        Body3DView { bodyPart in
            print("Selected body part: \(bodyPart)")
        }
        .previewDisplayName("3D Body View")
    }
}