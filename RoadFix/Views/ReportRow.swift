import SwiftUI

/// The text of a report row, shared by My Reports and the Staff Dashboard:
/// the description as the title, then the category (unless the description
/// only repeats it), the address, and one line with the status, upvotes and date.
struct ReportRowSummary: View {
    let report: Report
    @ObservedObject var reportService: ReportService
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(report.rowTitle)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)
            if report.rowTitle.localizedCaseInsensitiveCompare(report.category.title) != .orderedSame {
                Label(report.category.title, systemImage: report.category.systemImage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ReportAddressView(report: report, reportService: reportService)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
            ReportRowFooter(report: report)
                .padding(.top, 2)
        }
        .labelStyle(CompactLabelStyle())
    }
}

/// Status, upvotes and date side by side, or stacked when the text is so
/// large that they wouldn't fit on one line.
private struct ReportRowFooter: View {
    let report: Report
    @Environment(\.dynamicTypeSize) private var typeSize

    private var layout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 10))
    }

    var body: some View {
        layout {
            StatusBadge(status: report.status)
            Label("\(report.upvoteCount)", systemImage: "hand.thumbsup.fill")
            Text(report.createdAt.formatted(.relative(presentation: .named)))
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

/// Icon and text close together. In a List the default style puts the text in
/// a column after a wide icon slot, which leaves a gap.
struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            configuration.icon
            configuration.title
        }
    }
}

extension Report {
    /// A report sent with only a photo has no description; the category names it then.
    var rowTitle: String {
        let text = description.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? category.title : text
    }
}

extension ReportStatus {
    var systemImage: String {
        switch self {
        case .reported: return "exclamationmark.circle"
        case .inProgress: return "hammer"
        case .resolved: return "checkmark.circle"
        }
    }
}

/// Asks staff to confirm a status change, since every citizen sees it.
/// Set `requestedStatus` to show the dialog.
struct StatusChangeConfirmation: ViewModifier {
    let report: Report
    @ObservedObject var reportService: ReportService
    @Binding var requestedStatus: ReportStatus?

    func body(content: Content) -> some View {
        content.confirmationDialog(
            "Change the status?",
            isPresented: Binding(
                get: { requestedStatus != nil },
                set: { if !$0 { requestedStatus = nil } }
            ),
            titleVisibility: .visible,
            presenting: requestedStatus
        ) { status in
            Button("Mark as \(status.title)") {
                reportService.updateStatus(report, to: status)
            }
            Button("Cancel", role: .cancel) {}
        } message: { status in
            Text("Everyone will see this report as \(status.title).")
        }
    }
}
