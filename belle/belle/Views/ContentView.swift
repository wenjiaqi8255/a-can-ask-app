import SwiftUI
import SceneKit

struct ContentView: View {
    @StateObject private var appViewModel = AppViewModel()
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var selectedBodyPart: String?
    @State private var showingPainLevelSelector = false
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Header
                headerView

                // 3D Body View (placeholder for now)
                body3DView

                // Recent Symptoms
                recentSymptomsView

                Spacer()
            }
            .padding()
            .background(Color(.systemGroupedBackground))
            .navigationTitle("3D Body Health")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingSettings = true }) {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showingPainLevelSelector) {
                if let bodyPart = selectedBodyPart {
                    PainLevelSelectorView(
                        bodyPart: bodyPart,
                        onPainLevelSelected: { painLevel in
                            Task {
                                await appViewModel.submitSymptomEntry(bodyPart: bodyPart, painLevel: painLevel)
                            }
                        },
                        onCancel: {
                            selectedBodyPart = nil
                        }
                    )
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView(user: appViewModel.currentUser)
            }
            .alert("Error", isPresented: .constant(appViewModel.errorMessage != nil)) {
                Button("OK") {
                    appViewModel.errorMessage = nil
                }
            } message: {
                if let errorMessage = appViewModel.errorMessage {
                    Text(errorMessage)
                }
            }
            .onAppear {
                // Set user from authentication service
                if let currentUser = authViewModel.currentUser {
                    appViewModel.setCurrentUser(currentUser)
                }
            }
            .onChange(of: authViewModel.currentUser) { newUser in
                if let newUser = newUser {
                    appViewModel.setCurrentUser(newUser)
                }
            }
        }
    }

    private var headerView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("How are you feeling today?")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)

            if appViewModel.isAnalyzing {
                HStack {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("Analyzing symptom...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var body3DView: some View {
        VStack(spacing: 12) {
            Text("Tap on a body part to track symptoms")
                .font(.subheadline)
                .foregroundColor(.secondary)

            // Placeholder 3D view - will be replaced with actual SceneKit implementation
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemGray6))
                .frame(height: 300)
                .overlay(
                    VStack(spacing: 12) {
                        Image(systemName: "figure.walk")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                        Text("3D Body Model")
                            .font(.headline)
                        Text("Coming in Story 1.4")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                )
                .onTapGesture {
                    // Simulate body part selection for now
                    let bodyParts = ["head", "neck", "shoulders", "back", "arms", "hands", "legs", "feet"]
                    selectedBodyPart = bodyParts.randomElement()
                    showingPainLevelSelector = true
                }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }

    private var recentSymptomsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Symptoms")
                .font(.headline)
                .fontWeight(.semibold)

            if appViewModel.recentSymptoms.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "heart.text.square")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                    Text("No symptoms recorded yet")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text("Tap on the body model above to start tracking")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(appViewModel.recentSymptoms.prefix(3)) { entry in
                        SymptomEntryRow(entry: entry)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
}

struct SymptomEntryRow: View {
    let entry: SymptomEntry

    var body: some View {
        HStack(spacing: 12) {
            // Body part icon
            VStack {
                Image(systemName: bodyPartIcon(for: entry.bodyPart))
                    .font(.title2)
                    .foregroundColor(painColor(for: entry.painLevel))
                Text(entry.bodyPart.capitalized)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(width: 60)

            VStack(alignment: .leading, spacing: 4) {
                // Pain level indicator
                HStack {
                    Text("Pain Level:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(entry.painLevel)/10")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(painColor(for: entry.painLevel))
                    Spacer()
                    Text(entry.painSeverity)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(painColor(for: entry.painLevel).opacity(0.2))
                        .foregroundColor(painColor(for: entry.painLevel))
                        .cornerRadius(4)
                }

                // LLM analysis preview
                Text(entry.llmAnalysis)
                    .font(.subheadline)
                    .lineLimit(2)
                    .foregroundColor(.primary)

                // Timestamp
                Text(formatDate(entry.timestamp))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 8)
    }

    private func bodyPartIcon(for bodyPart: String) -> String {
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

    private func painColor(for level: Int) -> Color {
        switch level {
        case 1...3: return .green
        case 4...6: return .yellow
        case 7...8: return .orange
        case 9...10: return .red
        default: return .gray
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

#Preview {
    ContentView()
}