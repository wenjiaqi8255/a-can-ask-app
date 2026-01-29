import SwiftUI
import AuthenticationServices

struct SignInView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @Environment(\.dismiss) private var dismiss

    var onSignInSuccess: (() -> Void)?

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                // App Logo and Title
                VStack(spacing: 16) {
                    Image(systemName: "figure.walk")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                        .accessibilityLabel("3D Body Health Logo")

                    VStack(spacing: 8) {
                        Text("3D Body Health")
                            .font(.largeTitle)
                            .fontWeight(.bold)

                        Text("Track your symptoms with advanced AI analysis")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }

                Spacer()

                // Sign In Button
                VStack(spacing: 16) {
                    SignInWithAppleButton(
                        onRequest: { request in
                            request.requestedScopes = [.fullName, .email]
                        },
                        onCompletion: handleSignInCompletion
                    )
                    .signInWithAppleButtonStyle(.black)
                    .frame(height: 50)
                    .cornerRadius(8)
                    .padding(.horizontal, 32)

                    if authViewModel.isLoading {
                        HStack {
                            ProgressView()
                                .scaleEffect(0.8)
                            Text("Signing in...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Spacer()

                // Terms and Privacy
                VStack(spacing: 8) {
                    Text("By signing in, you agree to our")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    HStack(spacing: 16) {
                        Link("Terms of Service", destination: URL(string: "https://example.com/terms")!)
                            .font(.caption)
                            .foregroundColor(.blue)

                        Text("and")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Link("Privacy Policy", destination: URL(string: "https://example.com/privacy")!)
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
                .padding(.bottom, 32)
            }
            .navigationTitle("Sign In")
            .navigationBarHidden(true)
            .alert("Sign In Error", isPresented: $authViewModel.showingError) {
                Button("OK") {
                    authViewModel.clearError()
                }
            } message: {
                if let errorMessage = authViewModel.errorMessage {
                    Text(errorMessage)
                }
            }
        }
        .onAppear {
            Task {
                await authViewModel.restoreSession()
                if authViewModel.isSignedIn {
                    onSignInSuccess?()
                }
            }
        }
        .onChange(of: authViewModel.isSignedIn) { isSignedIn in
            print("🔄 isSignedIn changed to: \(isSignedIn)")
            if isSignedIn {
                print("✅ Login detected - triggering success callback")
                onSignInSuccess?()
            }
        }
    }

    private func handleSignInCompletion(_ result: Result<ASAuthorization, Error>) {
        Task {
            switch result {
            case .success:
                await authViewModel.signIn()
            case .failure(let error):
                authViewModel.showError(error.localizedDescription)
            }
        }
    }
}

#Preview {
    SignInView()
}