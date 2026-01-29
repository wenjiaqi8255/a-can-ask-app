import SwiftUI

struct SignOutButton: View {
    @ObservedObject var authViewModel: AuthViewModel
    @State private var showingSignOutConfirmation = false

    var style: SignOutStyle = .destructive

    var body: some View {
        Button(action: {
            showingSignOutConfirmation = true
        }) {
            HStack {
                Image(systemName: "arrow.right.square")
                Text("Sign Out")
            }
            .font(style.font)
            .foregroundColor(style.foregroundColor)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(style.backgroundColor)
            .cornerRadius(8)
        }
        .confirmationDialog("Sign Out", isPresented: $showingSignOutConfirmation) {
            Button("Sign Out", role: .destructive) {
                Task {
                    await authViewModel.signOut()
                }
            }
            Button("Cancel", role: .cancel) {
                // Do nothing
            }
        } message: {
            Text("Are you sure you want to sign out? Your health data will remain saved and will sync when you sign back in.")
        }
        .disabled(authViewModel.isLoading)
        .opacity(authViewModel.isLoading ? 0.6 : 1.0)
    }
}

enum SignOutStyle {
    case destructive
    case secondary
    case primary

    var font: Font {
        switch self {
        case .destructive:
            return .headline
        case .secondary:
            return .subheadline
        case .primary:
            return .headline
        }
    }

    var foregroundColor: Color {
        switch self {
        case .destructive:
            return .white
        case .secondary:
            return .secondary
        case .primary:
            return .white
        }
    }

    var backgroundColor: Color {
        switch self {
        case .destructive:
            return .red
        case .secondary:
            return .clear
        case .primary:
            return .blue
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        SignOutButton(authViewModel: AuthViewModel(), style: .destructive)
        SignOutButton(authViewModel: AuthViewModel(), style: .secondary)
        SignOutButton(authViewModel: AuthViewModel(), style: .primary)
    }
    .padding()
}