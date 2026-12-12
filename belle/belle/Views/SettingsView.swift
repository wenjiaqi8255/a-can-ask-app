import SwiftUI

@MainActor
struct SettingsView: View {
    let user: User?
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var notificationsEnabled = true
    @State private var darkModeEnabled = false
    @State private var hapticFeedbackEnabled = true

    var body: some View {
        NavigationStack {
            List {
                // User Section
                if let user = user {
                    Section {
                        HStack {
                            Image(systemName: "person.circle.fill")
                                .foregroundColor(.blue)
                                .font(.title2)
                            VStack(alignment: .leading) {
                                Text("User ID")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(user.id)
                                    .font(.monospaced(.body)())
                                    .textSelection(.enabled)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)

                        HStack {
                            Image(systemName: "calendar")
                                .foregroundColor(.green)
                                .font(.title2)
                            VStack(alignment: .leading) {
                                Text("Account Created")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(formatDate(user.createdAt))
                                    .font(.body)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    } header: {
                        Text("Account Information")
                    }
                }

                // Preferences Section
                Section {
                    Toggle("Notifications", isOn: $notificationsEnabled)
                        .onChange(of: notificationsEnabled) { _ in
                            saveSettings()
                        }

                    Toggle("Dark Mode", isOn: $darkModeEnabled)
                        .onChange(of: darkModeEnabled) { _ in
                            saveSettings()
                        }

                    Toggle("Haptic Feedback", isOn: $hapticFeedbackEnabled)
                        .onChange(of: hapticFeedbackEnabled) { _ in
                            saveSettings()
                        }
                } header: {
                    Text("Preferences")
                }

                // App Information Section
                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }

                    HStack {
                        Text("Build")
                        Spacer()
                        Text("1")
                            .foregroundColor(.secondary)
                    }

                    Link(destination: URL(string: "https://github.com/your-repo/bodyhealthtracker")!) {
                        HStack {
                            Text("GitHub Repository")
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("About")
                }

                // Account Management Section
                Section {
                    HStack {
                        SignOutButton(authViewModel: authViewModel, style: .destructive)
                    }
                } header: {
                    Text("Account Management")
                }

                // Development Section
                #if DEBUG
                Section {
                    HStack {
                        Text("Development Mode")
                        Spacer()
                        Text("Enabled")
                            .foregroundColor(.orange)
                            .font(.caption)
                    }

                    Button("Load Mock Data") {
                        loadMockData()
                    }
                    .foregroundColor(.blue)

                    Button("Clear All Data") {
                        clearAllData()
                    }
                    .foregroundColor(.red)
                } header: {
                    Text("Development")
                } footer: {
                    Text("These options are for development and testing purposes only.")
                }
                #endif
            }
            .navigationTitle("Settings")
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

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func saveSettings() {
        // In a real app, this would save to UserDefaults or CloudKit
        print("Settings saved: notifications=\(notificationsEnabled), darkMode=\(darkModeEnabled), haptics=\(hapticFeedbackEnabled)")
    }

    private func loadMockData() {
        // This would load mock data for development
        print("Loading mock data...")
    }

    private func clearAllData() {
        // This would clear all local data for development
        print("Clearing all data...")
    }
}

#Preview {
    SettingsView(user: .mockUser)
}