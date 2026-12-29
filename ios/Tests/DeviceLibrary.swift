import Foundation

@main
struct DeviceLibraryChecks {
    static func main() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = LocalStore(root: directory)
        let session = Session(id: UUID().uuidString, title: "Test", status: .saved, durationSeconds: 720)
        let audio = AudioRecording(id: "a", fileUrl: "test.m4a", durationSeconds: 720)
        let photo = PhotoAsset(id: "b", fileUrl: "test.jpg", takenAtOffsetSeconds: 90, ocrText: "private slide")
        var detail = SessionDetail(session: session, audio: audio, photos: [photo], transcript: [],
                                   summary: nil, resources: [], chatMessages: [])
        try await store.save(detail)
        let first = try await LocalStore(root: directory).listSessions()
        precondition(first.count == 1 && first[0].status == .saved)
        for i in 0..<8 {
            let clip = TranscriptSegment(id: String(i), startTimeSeconds: i * 90, endTimeSeconds: (i + 1) * 90,
                                          text: i == 7 ? "Jane discussed budgeting" : "Other topic")
            detail.appendSection(clip)
            try await store.save(detail)
            detail = try await LocalStore(root: directory).load(session.id)
            precondition(detail.transcript.last?.endTimeSeconds == (i + 1) * 90)
        }
        precondition(detail.photos.first?.transcriptSegment?.id == "1")
        precondition(detail.audio?.fileUrl == "test.m4a")
        let context = detail.relevantSections(for: "What about budgeting?")
        precondition(context.count == 6 && context.contains { $0.id == "7" })
        precondition(LocalStore.mediaURL("../test.m4a", folder: "Recordings") == nil)
        precondition(LocalStore.mediaURL("https://example.com/test", folder: "Photos") == nil)
        detail.session.status = .ready
        detail.summary = Summary(shortSummary: "Notes", detailedSummary: "More", keyPointsJson: [], actionItemsJson: [])
        detail.chatMessages = [ChatMessage(id: "c", role: .assistant, content: "Reply")]
        try await store.save(detail)
        let saved = try await LocalStore(root: directory).load(session.id)
        precondition(saved.session.status == .ready && saved.summary?.shortSummary == "Notes")
        precondition(saved.chatMessages.first?.content == "Reply")
        print("Device library, resume, slide alignment, context selection and chat persistence passed.")
    }
}
