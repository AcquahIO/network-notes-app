import SwiftUI

struct ShareSheetView: View {
    let detail: SessionDetail
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let summary = detail.summary {
                    ShareLink(item: ([detail.session.title, summary.shortSummary, summary.detailedSummary]
                        + summary.keyPointsJson + summary.actionItemsJson).joined(separator: "\n\n")) {
                        Label("Share notes", systemImage: "doc.text")
                    }
                }
                if !detail.transcript.isEmpty {
                    ShareLink(item: detail.transcript.map(\.text).joined(separator: "\n\n")) {
                        Label("Share transcript", systemImage: "text.quote")
                    }
                }
                if let audio = detail.audio, let url = LocalStore.mediaURL(audio.fileUrl, folder: "Recordings") {
                    ShareLink(item: url) { Label("Share original audio", systemImage: "waveform") }
                }
            }
            .navigationTitle("Share session")
            .toolbar { Button("Close") { dismiss() } }
        }
        .presentationDetents([.medium])
    }
}
