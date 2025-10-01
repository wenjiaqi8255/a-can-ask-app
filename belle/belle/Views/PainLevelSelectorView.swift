import SwiftUI

@MainActor
struct PainLevelSelectorView: View {
    let bodyPart: String
    let onPainLevelSelected: (Int) -> Void
    let onCancel: () -> Void

    @State private var selectedPainLevel: Int = 5
    @State private var isDragging = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Text("Pain Level")
                        .font(.title)
                        .fontWeight(.bold)

                    Text("How much pain are you experiencing in your \(bodyPart)?")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }

                // Pain Level Display
                VStack(spacing: 16) {
                    Text("\(selectedPainLevel)")
                        .font(.system(size: 80, weight: .bold, design: .rounded))
                        .foregroundColor(painColor(selectedPainLevel))

                    Text(painDescription(selectedPainLevel))
                        .font(.headline)
                        .foregroundColor(painColor(selectedPainLevel))
                        .multilineTextAlignment(.center)

                    // Pain Scale
                    HStack {
                        ForEach(1...10, id: \.self) { level in
                            VStack(spacing: 4) {
                                Circle()
                                    .fill(selectedPainLevel >= level ? painColor(level) : Color.gray.opacity(0.3))
                                    .frame(width: 12, height: 12)
                                    .scaleEffect(selectedPainLevel == level ? 1.2 : 1.0)
                                    .animation(.easeInOut(duration: 0.2), value: selectedPainLevel)

                                Text("\(level)")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }

                    // Slider
                    Slider(
                        value: Binding(
                            get: { Double(selectedPainLevel) },
                            set: { newValue in
                                selectedPainLevel = Int(round(newValue))
                            }
                        ),
                        in: 1...10,
                        step: 1
                    )
                    .accentColor(painColor(selectedPainLevel))
                    .onChange(of: selectedPainLevel) { _ in
                        // Add haptic feedback
                        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                        impactFeedback.impactOccurred()
                    }
                }

                // Body Part Visualization
                VStack(spacing: 8) {
                    Text(bodyPartIcon)
                        .font(.system(size: 60))
                        .foregroundColor(painColor(selectedPainLevel))
                    Text(bodyPart.capitalized)
                        .font(.headline)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)

                Spacer()

                // Action Buttons
                VStack(spacing: 12) {
                    Button(action: {
                        onPainLevelSelected(selectedPainLevel)
                    }) {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Submit Symptom")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(painColor(selectedPainLevel))
                        .cornerRadius(12)
                    }

                    Button("Cancel", action: onCancel)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .navigationBarHidden(true)
            .presentationDetents([.medium, .large])
        }
    }

    private func painColor(_ level: Int) -> Color {
        switch level {
        case 1...3:
            return .green
        case 4...6:
            return .yellow
        case 7...8:
            return .orange
        case 9...10:
            return .red
        default:
            return .gray
        }
    }

    private func painDescription(_ level: Int) -> String {
        switch level {
        case 1...2:
            return "Very Mild Pain"
        case 3...4:
            return "Mild Pain"
        case 5...6:
            return "Moderate Pain"
        case 7...8:
            return "Severe Pain"
        case 9...10:
            return "Very Severe Pain"
        default:
            return "Unknown"
        }
    }

    private var bodyPartIcon: String {
        switch bodyPart.lowercased() {
        case "head": return "head.profile"
        case "neck": return "figure.arms.open"
        case "shoulders": return "figure.arms.open"
        case "back": return "figure.walk"
        case "arms": return "figure.arms.open"
        case "hands": return "hand.tap"
        case "legs": return "figure.walk"
        case "feet": return "figure.walk"
        default: return "questionmark.circle"
        }
    }
}

#Preview {
    PainLevelSelectorView(
        bodyPart: "head",
        onPainLevelSelected: { _ in },
        onCancel: { }
    )
}