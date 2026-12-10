import SwiftUI

/// The privacy policy and terms of use, shown from sign-up and Settings.
/// They describe what the app actually stores (see ReportService and
/// AuthViewModel), so update them whenever that changes.
enum LegalDocument: String, Identifiable {
    case privacy
    case terms

    var id: String { rawValue }

    var title: String {
        switch self {
        case .privacy: return String(localized: "Privacy Policy")
        case .terms: return String(localized: "Terms of Use")
        }
    }

    static let lastUpdated = DateComponents(calendar: .current, year: 2026, month: 11, day: 16).date ?? .now

    struct Section: Identifiable {
        let heading: String
        let body: String
        var id: String { heading }
    }

    // The text itself is in LegalDocumentContent.swift: it's content, not logic.
    var sections: [Section] {
        switch self {
        case .privacy: return Self.privacySections
        case .terms: return Self.termsSections
        }
    }
}

struct LegalDocumentView: View {
    let document: LegalDocument

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ForEach(document.sections) { section in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(section.heading)
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        Text(section.body)
                            .font(.body)
                    }
                }
                Text("Last updated \(LegalDocument.lastUpdated.formatted(date: .long, time: .omitted))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 600, alignment: .leading)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(document.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        LegalDocumentView(document: .privacy)
    }
}
