import SwiftUI

enum SessionStatus { case ready, saved, recording, processing, failed }

struct Summary {
    let shortSummary: String
    let detailedSummary: String
    let keyPointsJson: [String]
}

struct Session: Identifiable {
    let id: String
    let title: String
    let date: String
    let displayDuration: String
    let status: SessionStatus
    let notes: Summary?

    var summary: String? { notes?.shortSummary }
    var photoCount: Int? { 0 }
}

let samples = [
    Session(
        id: "1", title: "Opening keynote", date: "Jun 12",
        displayDuration: "32:16", status: .ready,
        notes: Summary(
            shortSummary: "A useful introduction starts with a specific question about someone’s work.",
            detailedSummary: "After the talk, ask which idea the speaker changed their mind about. Write down the answer and use it to personalize your follow-up.",
            keyPointsJson: ["Ask one open question.", "Follow up within two days."]
        )
    ),
    Session(
        id: "2", title: "Founder panel", date: "Jun 11",
        displayDuration: "41:08", status: .saved, notes: nil
    ),
    Session(
        id: "3", title: "Design for trust", date: "Jun 10",
        displayDuration: "18:42", status: .ready,
        notes: Summary(
            shortSummary: "Show people where their data goes before asking for access.",
            detailedSummary: "Explain permissions at the moment of use. Let people explore the app even when they decline access.",
            keyPointsJson: ["Explain the benefit first.", "Make permissions reversible."]
        )
    )
]

class SessionListViewModel: ObservableObject {
    let sessions = samples
    let isLoading = false
}

class StudyViewModel: ObservableObject {
    let sessions = samples.filter { $0.status == .ready }
    let isLoading = false
}
