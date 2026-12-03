import SwiftUI

/// Says why the reports didn't load (instead of an empty map or list) and
/// offers to try again. Shown on the map, in My Reports and on the Staff
/// Dashboard when ReportService's live listeners stop with an error.
struct LoadErrorBanner: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text("Couldn't load the reports")
                    .font(.subheadline.bold())
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button("Try Again", action: retry)
                .font(.footnote.bold())
                .buttonStyle(.bordered)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color(.separator))
        }
        .accessibilityElement(children: .combine)
    }
}
