//
//  AccountView.swift
//  RoadFix
//

import SwiftUI

/// Everything about the signed-in account in one place, like the Apple ID
/// screen in the iPhone's Settings: who you are, whether your email is
/// confirmed, your password, signing out and deleting the account.
/// Opened from the header card in Settings and the account button on the map.
struct AccountView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var confirmSignOut = false
    @State private var isSendingEmail = false
    @State private var verificationMessage: String?

    var body: some View {
        Form {
            detailsSection
            passwordSection
            signOutSection
            deleteAccountSection
        }
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.inline)
        // Picks up a link the user opened since the screen was last shown.
        // A failed check (offline) keeps the last known status.
        .task {
            try? await authViewModel.refreshEmailVerification()
        }
    }

    private var detailsSection: some View {
        Section {
            LabeledContent("Email", value: authViewModel.currentUser?.email ?? "")
            LabeledContent("Role", value: authViewModel.currentUser?.roleName ?? "")
            verificationRow
        } footer: {
            if let verificationMessage {
                Text(verificationMessage)
            } else if !authViewModel.isEmailVerified {
                Text("Confirm your email to send reports. Open the link we sent you, then come back here.")
            }
        }
    }

    // The status is the row's value; when it's not confirmed yet the row
    // also offers to send the email again, so it isn't a dead end.
    @ViewBuilder
    private var verificationRow: some View {
        if authViewModel.isEmailVerified {
            LabeledContent("Email Status") {
                Text("\(Image(systemName: "checkmark.seal.fill")) \(String(localized: "Verified"))")
                    .foregroundStyle(.green)
            }
        } else {
            LabeledContent("Email Status", value: String(localized: "Not Verified"))
            Button(action: resendVerificationEmail) {
                if isSendingEmail {
                    ProgressView()
                } else {
                    Text("Send the Email Again")
                }
            }
            .disabled(isSendingEmail)
        }
    }

    private var passwordSection: some View {
        Section {
            NavigationLink("Change Password") {
                ChangePasswordView()
            }
        }
    }

    // An action, not a screen: no arrow, and not red, because signing in
    // again undoes it.
    private var signOutSection: some View {
        Section {
            Button("Sign Out") {
                confirmSignOut = true
            }
            .signOutConfirmation(isPresented: $confirmSignOut, authViewModel: authViewModel)
        }
    }

    // Last and red: it can't be undone. It opens a screen that asks for the
    // password, so it keeps its arrow.
    private var deleteAccountSection: some View {
        Section {
            NavigationLink {
                DeleteAccountView()
            } label: {
                Text("Delete Account")
                    .foregroundStyle(.red)
            }
        }
    }

    private func resendVerificationEmail() {
        isSendingEmail = true
        Task {
            do {
                try await authViewModel.resendVerificationEmail()
                verificationMessage = String(localized: "Email sent. It can take a few minutes to arrive.")
            } catch {
                // Too many requests, no connection, or (sent to Sentry)
                // something unexpected.
                verificationMessage = ErrorMessage.describe(error, action: "resend verification email")
            }
            isSendingEmail = false
        }
    }
}

/// The card at the top of Settings: who is signed in, at a glance.
/// Tapping it opens AccountView.
struct AccountHeader: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    private var email: String { authViewModel.currentUser?.email ?? "" }

    var body: some View {
        HStack(spacing: 14) {
            Text(email.first.map { String($0).uppercased() } ?? "?")
                .font(.title2.bold())
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Color.accentColor.gradient, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(email)
                    .font(.headline)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(statusLine)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
    }

    // e.g. "Citizen · Verified"
    private var statusLine: String {
        let role = authViewModel.currentUser?.roleName ?? ""
        let status = authViewModel.isEmailVerified
            ? String(localized: "Verified")
            : String(localized: "Not Verified")
        return "\(role) · \(status)"
    }
}

extension AppUser {
    // Own keys, because "Staff" is also the Staff Dashboard tab, which some
    // languages word differently from one person's role.
    var roleName: String {
        isStaff
            ? String(localized: "settings.role.staff", defaultValue: "Staff", comment: "A user's role in Settings")
            : String(localized: "settings.role.citizen", defaultValue: "Citizen", comment: "A user's role in Settings")
    }
}

extension View {
    /// Asks before signing out.
    func signOutConfirmation(isPresented: Binding<Bool>, authViewModel: AuthViewModel) -> some View {
        confirmationDialog("Sign out of RoadFix?", isPresented: isPresented, titleVisibility: .visible) {
            Button("Sign Out", role: .destructive) {
                authViewModel.signOut()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}
