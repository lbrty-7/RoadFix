import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var reportService = ReportService()
    @State private var showingNewReport = false
    @State private var confirmSignOut = false

    // The user's reports whose status staff changed since they last looked.
    private var updatedReportCount: Int {
        guard let uid = authViewModel.currentUser?.id else { return 0 }
        return reportService.myReports.filter { $0.reporterId == uid && reportService.hasUnseenUpdate($0) }.count
    }

    var body: some View {
        TabView {
            NavigationStack {
                MapView(reportService: reportService, showingNewReport: $showingNewReport)
                    // The system navigation bar draws a blurred band over the map,
                    // so hide it and float the title and account button on the map instead.
                    .toolbarVisibility(.hidden, for: .navigationBar)
                    .overlay(alignment: .top) {
                        VStack(spacing: 8) {
                            HStack {
                                Text("RoadFix")
                                    .font(.title.bold())
                                Spacer()
                                accountMenu
                            }
                            // An empty map would otherwise look like there
                            // are no reports.
                            if let error = reportService.reportsLoadError {
                                LoadErrorBanner(message: error, retry: reportService.retryListening)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                    }
            }
            .tabItem {
                Label("Map", systemImage: "map.fill")
            }

            NavigationStack {
                MyReportsView(reportService: reportService)
                    .navigationTitle("My Reports")
            }
            .tabItem {
                Label("My Reports", systemImage: "list.bullet.rectangle")
            }
            .badge(updatedReportCount)

            // Only staff accounts get the dashboard. The role comes from the
            // user's Firestore profile, and firestore.rules enforces the same
            // check server-side for status changes.
            if authViewModel.currentUser?.isStaff == true {
                NavigationStack {
                    StaffDashboardView(reportService: reportService)
                        .navigationTitle("Staff Dashboard")
                }
                .tabItem {
                    Label("Staff", systemImage: "checklist")
                }
            }

            NavigationStack {
                SettingsView()
                    .navigationTitle("Settings")
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape")
            }
        }
        .sheet(isPresented: $showingNewReport) {
            NewReportView(reportService: reportService)
                .environmentObject(authViewModel)
        }
        .reportActionErrorAlert(reportService)
        .onAppear {
            CrashReporting.addBreadcrumb("Opened main screen", category: "navigation")
            reportService.startListening()
        }
        .onDisappear {
            reportService.stopListening()
        }
    }

    private var accountMenu: some View {
        Menu {
            if let user = authViewModel.currentUser {
                Text(user.email)
                Text(user.isStaff ? "Role: Staff" : "Role: Citizen")
            }
            Button("Sign Out", role: .destructive) {
                confirmSignOut = true
            }
        } label: {
            Image(systemName: "person.crop.circle")
                .font(.title2)
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .background(Color(.systemBackground), in: .circle)
                .overlay(Circle().strokeBorder(Color(.separator)))
        }
        .tint(.primary)
        .accessibilityLabel("Account")
        .signOutConfirmation(isPresented: $confirmSignOut, authViewModel: authViewModel)
    }
}

#Preview {
    ContentView()
        .environmentObject(AuthViewModel())
}
