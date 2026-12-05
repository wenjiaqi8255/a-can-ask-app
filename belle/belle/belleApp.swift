//
//  belleApp.swift
//  belle
//
//  Created by 温嘉琪 on 2025/10/1.
//

import SwiftUI
import CloudKit
import UserNotifications

// MARK: - App Lifecycle Notifications

extension Notification.Name {
    static let appDidBecomeActive = Notification.Name("appDidBecomeActive")
    static let appWillResignActive = Notification.Name("appWillResignActive")
    static let appDidEnterBackground = Notification.Name("appDidEnterBackground")
}

@main
struct belleApp: App {
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var syncManager = SyncManager.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        #if DEBUG
        // demo 态不请求通知授权，截图/UAT 不被系统弹窗打断。
        if !DemoModeConfig.isActive {
            registerForRemoteNotifications()
        }
        #else
        registerForRemoteNotifications()
        #endif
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
            .onChange(of: scenePhase) { newPhase in
                handleScenePhaseChange(to: newPhase)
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

    private func handleScenePhaseChange(to newPhase: ScenePhase) {
        switch newPhase {
        case .active:
            print("✅ App became active - resuming performance monitoring")
            // Resume performance monitoring when app becomes active
            NotificationCenter.default.post(name: .appDidBecomeActive, object: nil)
        case .inactive:
            print("⏸ App becoming inactive - pausing performance monitoring")
            // Pause performance monitoring when app becomes inactive
            NotificationCenter.default.post(name: .appWillResignActive, object: nil)
        case .background:
            print("⏸ App entered background - pausing performance monitoring")
            // Pause performance monitoring when app enters background
            NotificationCenter.default.post(name: .appDidEnterBackground, object: nil)
        @unknown default:
            break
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
