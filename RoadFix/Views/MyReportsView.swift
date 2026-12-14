import SwiftUI

struct MyReportsView: View {
    @ObservedObject var reportService: ReportService
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var selectedReport: Report?

    private var myReports: [Report] {
        guard let uid = authViewModel.currentUser?.id else { return [] }
        return reportService.myReports.filter { $0.reporterId == uid }
    }

    var body: some View {
        content
            .safeAreaInset(edge: .top) {
                if let error = reportService.myReportsLoadError {
                    LoadErrorBanner(message: error, retry: reportService.retryListening)
                        .padding(.horizontal)
                }
            }
            .sheet(item: $selectedReport) { report in
                ReportDetailView(reportID: report.id, reportService: reportService)
            }
    }

    @ViewBuilder
    private var content: some View {
        if myReports.isEmpty && reportService.myReportsLoadError != nil {
            // The banner says why the list is empty.
            Color.clear
        } else if myReports.isEmpty {
            ContentUnavailableView(
                "No Reports Yet",
                systemImage: "tray",
                description: Text("Issues you report from the map will show up here.")
            )
        } else {
            List(myReports) { report in
                Button {
                    selectedReport = report
                } label: {
                    MyReportRow(report: report, reportService: reportService)
                }
                .tint(.primary)
            }
        }
    }
}

// Small dot before the text, like an unread marker in Mail.
private struct UpdatedLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.font(.system(size: 6))
            configuration.title
        }
    }
}

private struct MyReportRow: View {
    let report: Report
    @ObservedObject var reportService: ReportService
    @ScaledMetric private var iconSize: CGFloat = 32

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            categoryIcon
            VStack(alignment: .leading, spacing: 4) {
                updateMarker
                ReportRowSummary(report: report, reportService: reportService)
            }
        }
        .padding(.vertical, 2)
    }

    // The category's symbol on a circle in the status colour. The row
    // already names both, so VoiceOver skips it.
    private var categoryIcon: some View {
        Image(systemName: report.category.systemImage)
            .font(.footnote.bold())
            .foregroundStyle(.white)
            .frame(width: iconSize, height: iconSize)
            .background(report.status.color)
            .clipShape(Circle())
            .accessibilityHidden(true)
    }

    // Waiting to Send, or Updated when staff changed it since it was last opened.
    @ViewBuilder
    private var updateMarker: some View {
        if report.isPending {
            Label("Waiting to Send", systemImage: "icloud.and.arrow.up")
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
                .labelStyle(CompactLabelStyle())
        } else if reportService.hasUnseenUpdate(report) {
            Label("Updated", systemImage: "circle.fill")
                .font(.caption2.bold())
                .foregroundStyle(.blue)
                .labelStyle(UpdatedLabelStyle())
        }
    }
}
