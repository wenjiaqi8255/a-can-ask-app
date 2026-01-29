//
//  belleApp.swift
//  belle
//
//  Created by 温嘉琪 on 2025/10/1.
//

import SwiftUI
import CloudKit

@main
struct belleApp: App {
    @StateObject private var authViewModel = AuthViewModel()

    var body: some Scene {
        WindowGroup {
            Group {
                if authViewModel.isSignedIn {
                    MainTabView()
                        .environmentObject(authViewModel)
                } else {
                    SignInView(onSignInSuccess: {
                        // Sign in successful, ContentView will update automatically
                    })
                    .environmentObject(authViewModel)
                }
            }
            .task {
                await authViewModel.restoreSession()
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
