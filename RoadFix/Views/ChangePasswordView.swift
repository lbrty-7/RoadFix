import SwiftUI

struct ChangePasswordView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showSuccess = false

    private var email: String {
        authViewModel.currentUser?.email ?? ""
    }

    private var validationMessage: String? {
        if !newPassword.isEmpty, let problem = PasswordPolicy.problem(with: newPassword, email: email) {
            return problem
        }
        if !confirmPassword.isEmpty && newPassword != confirmPassword {
            return String(localized: "The new passwords don't match.")
        }
        return nil
    }

    private var canSave: Bool {
        !currentPassword.isEmpty
            && PasswordPolicy.isAcceptable(newPassword, email: email)
            && newPassword == confirmPassword
            && !isSaving
    }

    var body: some View {
        Form {
            currentPasswordSection
            newPasswordSection
            errorSection
            saveSection
        }
        .navigationTitle("Change Password")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Password Changed", isPresented: $showSuccess) {
            Button("OK") { dismiss() }
        } message: {
            Text("Use your new password the next time you log in.")
        }
    }

    private var currentPasswordSection: some View {
        Section("Current Password") {
            SecureField("Current password", text: $currentPassword)
                .textContentType(.password)
        }
    }

    // The new password twice, with the first problem found under them.
    private var newPasswordSection: some View {
        Section {
            SecureField("New password", text: $newPassword)
                .textContentType(.newPassword)
            SecureField("Confirm new password", text: $confirmPassword)
                .textContentType(.newPassword)
        } header: {
            Text("New Password")
        } footer: {
            if let validationMessage {
                Text(validationMessage)
                    .foregroundStyle(.red)
            }
        }
    }

    @ViewBuilder
    private var errorSection: some View {
        if let errorMessage {
            Section {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
            }
        }
    }

    private var saveSection: some View {
        Section {
            Button(action: save) {
                if isSaving {
                    ProgressView()
                } else {
                    Text("Change Password")
                }
            }
            .disabled(!canSave)
        }
    }

    private func save() {
        isSaving = true
        errorMessage = nil
        Task {
            do {
                try await authViewModel.changePassword(currentPassword: currentPassword, newPassword: newPassword)
                showSuccess = true
            } catch {
                errorMessage = AuthViewModel.accountErrorMessage(error)
            }
            isSaving = false
        }
    }
}
