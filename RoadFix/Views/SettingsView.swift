import SwiftUI
import CoreLocation

struct SettingsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var locationStatus: CLAuthorizationStatus = .notDetermined

    private var locationStatusText: String {
        switch locationStatus {
        case .authorizedWhenInUse, .authorizedAlways: return String(localized: "While Using the App")
        case .denied: return String(localized: "Off")
        case .restricted: return String(localized: "Restricted")
        case .notDetermined: return String(localized: "Not Asked Yet")
        @unknown default: return String(localized: "Unknown")
        }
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
        }
        .onAppear(perform: refreshLocationStatus)
        .onChange(of: scenePhase) { _, phase in
            // Pick up changes made in the iOS Settings app.
            if phase == .active { refreshLocationStatus() }
        }
    }

    // Who is signed in, at a glance. Everything else about the account
    // (password, signing out, deleting it) is on AccountView.
    private var accountSection: some View {
        Section {
            NavigationLink {
                AccountView()
            } label: {
                AccountHeader()
            }
        }
    }

    private var privacySection: some View {
        Section {
            // One row: it shows the current choice and changes it in the
            // iOS Settings app (↗: it leaves RoadFix, so no arrow).
            Button(action: openIOSSettings) {
                LabeledContent("Location Access") {
                    HStack(spacing: 6) {
                        Text(locationStatusText)
                        Image(systemName: "arrow.up.forward.app")
                            .accessibilityHidden(true)
                    }
                }
            }
            .tint(.primary)
            .accessibilityHint("Opens the iOS Settings app")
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

    private func openIOSSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            openURL(url)
        }
    }

    private func refreshLocationStatus() {
        locationStatus = CLLocationManager().authorizationStatus
    }
}
