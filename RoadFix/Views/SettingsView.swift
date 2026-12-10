import SwiftUI
import CoreLocation

struct SettingsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var locationStatus: CLAuthorizationStatus = .notDetermined
    @State private var confirmSignOut = false

    private var locationStatusText: String {
        switch locationStatus {
        case .authorizedWhenInUse, .authorizedAlways: return String(localized: "While Using the App")
        case .denied: return String(localized: "Off")
        case .restricted: return String(localized: "Restricted")
        case .notDetermined: return String(localized: "Not Asked Yet")
        @unknown default: return String(localized: "Unknown")
        }
    }

    // Own keys, because "Staff" is also the Staff Dashboard tab, which some
    // languages word differently from one person's role.
    private var roleText: String {
        authViewModel.currentUser?.isStaff == true
            ? String(localized: "settings.role.staff", defaultValue: "Staff", comment: "A user's role in Settings")
            : String(localized: "settings.role.citizen", defaultValue: "Citizen", comment: "A user's role in Settings")
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        Form {
            accountSection
            privacySection
            aboutSection
            signOutSection
            deleteAccountSection
        }
        .onAppear(perform: refreshLocationStatus)
        .onChange(of: scenePhase) { _, phase in
            // Pick up changes made in the iOS Settings app.
            if phase == .active { refreshLocationStatus() }
        }
    }

    private var accountSection: some View {
        Section("Account") {
            LabeledContent("Email", value: authViewModel.currentUser?.email ?? "")
            LabeledContent("Role", value: roleText)
            LabeledContent("Email Verified", value: authViewModel.isEmailVerified ? String(localized: "Yes") : String(localized: "No"))
            NavigationLink("Change Password") {
                ChangePasswordView()
            }
        }
    }

    private var privacySection: some View {
        Section {
            LabeledContent("Location Access", value: locationStatusText)
            Button("Open iOS Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
        } header: {
            Text("Privacy")
        } footer: {
            Text("RoadFix only uses your location while the app is open, to pin new reports and show where you are on the map.")
        }
    }

    private var aboutSection: some View {
        Section("About") {
            NavigationLink("Privacy Policy") {
                LegalDocumentView(document: .privacy)
            }
            NavigationLink("Terms of Use") {
                LegalDocumentView(document: .terms)
            }
            LabeledContent("Version", value: appVersion)
        }
    }

    private var signOutSection: some View {
        Section {
            Button("Sign Out", role: .destructive) {
                confirmSignOut = true
            }
            .signOutConfirmation(isPresented: $confirmSignOut, authViewModel: authViewModel)
        }
    }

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

    private func refreshLocationStatus() {
        locationStatus = CLLocationManager().authorizationStatus
    }
}

extension View {
    /// Asks before signing out, from Settings and from the map's account menu.
    func signOutConfirmation(isPresented: Binding<Bool>, authViewModel: AuthViewModel) -> some View {
        confirmationDialog("Sign out of RoadFix?", isPresented: isPresented, titleVisibility: .visible) {
            Button("Sign Out", role: .destructive) {
                authViewModel.signOut()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}
