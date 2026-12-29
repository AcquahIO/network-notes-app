import SwiftUI

struct AuthView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var isRegistering = false

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient().ignoresSafeArea()
            VStack(spacing: Spacing.xl) {
                Spacer(minLength: 36)
                brandHeader
                authPanel
                Spacer(minLength: 28)
            }
            .padding(.horizontal, Spacing.xl)
        }
        .alert("Sign in", isPresented: Binding(
            get: { authVM.errorMessage != nil },
            set: { if !$0 { authVM.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(authVM.errorMessage ?? "")
        }
    }

    private var brandHeader: some View {
        VStack(spacing: Spacing.md) {
            Text("Conference\nNote AI")
                .font(Typography.display)
                .multilineTextAlignment(.center)
                .foregroundColor(AppColors.textPrimary)
                .lineSpacing(-2)
            Text("Sign in to sync your sessions across devices.")
                .font(Typography.caption)
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    private var authPanel: some View {
        VStack(spacing: Spacing.md) {
            VStack(spacing: Spacing.md) {
                TextField(text: $authVM.email, prompt: Text("Email").foregroundColor(AppColors.textSecondary)) {
                    Text("Email")
                }
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .consoleTextField()

                SecureField(text: $authVM.password, prompt: Text("Password").foregroundColor(AppColors.textSecondary)) {
                    Text("Password")
                }
                .textContentType(.password)
                .consoleTextField()
            }

            Button(action: { Task { await submit() } }) {
                Text(isRegistering ? "Create account" : "Sign in")
            }
            .buttonStyle(ConsolePrimaryButtonStyle())

            Button(action: { authVM.continueAsGuest() }) {
                Text("Continue as guest")
            }
            .buttonStyle(ConsoleSecondaryButtonStyle())

            HStack {
                Rectangle().fill(AppColors.border).frame(height: 1)
                Text("or")
                    .font(Typography.micro)
                    .foregroundColor(AppColors.textSecondary)
                Rectangle().fill(AppColors.border).frame(height: 1)
            }
            .padding(.vertical, Spacing.xs)

            Button(action: { isRegistering.toggle() }) {
                Text(isRegistering ? "Already have an account? Sign in" : "New here? Create account")
                    .font(Typography.caption)
                    .foregroundColor(AppColors.textSecondary)
            }
            .buttonStyle(.plain)
        }
        .glassPanel(cornerRadius: 24, padding: Spacing.lg)
    }

    private func submit() async {
        if isRegistering {
            await authVM.register()
        } else {
            await authVM.login()
        }
    }
}
