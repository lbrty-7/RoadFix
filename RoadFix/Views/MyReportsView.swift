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

    var body: some View {
        HStack(spacing: 12) {
            categoryIcon
            summary
            Spacer()
            statusColumn
        }
    }

    // The category's symbol on a circle in the status colour.
    private var categoryIcon: some View {
        Image(systemName: report.category.systemImage)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 32, height: 32)
            .background(report.status.color)
            .clipShape(Circle())
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(report.category.title)
                .font(.subheadline.bold())
            ReportAddressView(report: report, reportService: reportService)
                .font(.caption)
                .lineLimit(1)
            Text(report.description)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(report.createdAt.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    // Waiting to Send or Updated, then the status and the upvote count.
    private var statusColumn: some View {
        VStack(alignment: .trailing, spacing: 6) {
            if report.isPending {
                Label("Waiting to Send", systemImage: "icloud.and.arrow.up")
                    .font(.caption2.bold())
                    .foregroundStyle(.secondary)
            } else if reportService.hasUnseenUpdate(report) {
                Label("Updated", systemImage: "circle.fill")
                    .font(.caption2.bold())
                    .foregroundStyle(.blue)
                    .labelStyle(UpdatedLabelStyle())
            }
            StatusBadge(status: report.status)
            Label("\(report.upvoteCount)", systemImage: "hand.thumbsup.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
