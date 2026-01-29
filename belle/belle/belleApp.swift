//
//  belleApp.swift
//  belle
//
//  Created by 温嘉琪 on 2025/10/1.
//

import SwiftUI
import CloudKit
import UserNotifications

@main
struct belleApp: App {
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var syncManager = SyncManager.shared

    init() {
        // Register for remote notifications
        registerForRemoteNotifications()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if authViewModel.isSignedIn {
                    MainTabView()
                        .environmentObject(authViewModel)
                        .environmentObject(syncManager)
                } else {
                    SignInView(onSignInSuccess: {
                        // Sign in successful - the AuthViewModel state change will trigger UI update
                        print("✅ Login successful - navigating to main app")
                    })
                    .environmentObject(authViewModel)
                }
            }
            .task {
                await authViewModel.restoreSession()
            }
          }
    }

    private func registerForRemoteNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if granted {
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
                print("✅ Remote notification authorization granted")
            } else if let error = error {
                print("❌ Remote notification authorization failed: \(error)")
            }
        }
    }
}


// MARK: - Main Tab View

struct MainTabView: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    var body: some View {
        TabView {
            ContentView()
                .tabItem {
                    Image(systemName: "figure.walk")
                    Text("Track")
                }
                .environmentObject(authViewModel)

            Text("History")
                .tabItem {
                    Image(systemName: "clock")
                    Text("History")
                }

            Text("Insights")
                .tabItem {
                    Image(systemName: "chart.bar")
                    Text("Insights")
                }

            SettingsView(user: authViewModel.currentUser)
                .tabItem {
                    Image(systemName: "gearshape")
                    Text("Settings")
                }
        }
    }
}
