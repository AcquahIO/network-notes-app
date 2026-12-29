import Foundation

@MainActor
final class SessionDetailViewModel: ObservableObject {
    @Published var detail: SessionDetail?
    @Published var isLoading = false
    @Published var progress: String?
    @Published var errorMessage: String?
    @Published var selectedPhoto: PhotoAsset?
    @Published var chatInput = ""
    @Published var isChatSending = false
    @Published var contextSpeakers: [SpeakerInfo] = []
    @Published var topicContext = ""
    @Published var preferredLanguage = Locale.current.language.languageCode?.identifier ?? "en"

    private var processingTask: Task<Void, Never>?

    func generateNotes() {
        guard processingTask == nil else { return }
        processingTask = Task {
            defer { processingTask = nil }
            await regenerateSummary()
        }
    }

    func cancelProcessing() { processingTask?.cancel() }

    private let api = APIClient.shared
    private let store = LocalStore.shared
    private var language: String {
        preferredLanguage.isEmpty ? Locale.current.language.languageCode?.identifier ?? "en" : preferredLanguage
    }

    func load(sessionId: String) async {
        guard !isLoading, !isChatSending else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let saved = try await store.load(sessionId)
            detail = saved
            contextSpeakers = saved.session.speakerMetadata?.speakers ?? []
            topicContext = saved.session.topicContext ?? ""
            preferredLanguage = saved.session.summaryLanguage ?? language
        } catch { errorMessage = error.localizedDescription }
    }

    private func regenerateSummary() async {
        guard var draft = detail, !isLoading, !isChatSending else { return }
        isLoading = true
        defer { isLoading = false; progress = nil }
        do {
            guard let duration = draft.session.durationSeconds, duration > 0,
                  let audio = draft.audio, let url = LocalStore.mediaURL(audio.fileUrl, folder: "Recordings")
            else { throw NotesError("No recording found.") }
            var start = draft.transcript.last?.endTimeSeconds ?? 0
            while start < duration {
                try Task.checkCancellation()
                let end = min(start + 90, duration)
                progress = "Transcribing section \(start / 90 + 1) of \((duration + 89) / 90)…"
                let section = try await api.transcribe(url, from: start, to: end)
                draft.appendSection(section)
                try await store.save(draft)
                detail = draft
                start = end
            }
            try Task.checkCancellation()
            progress = "Writing your notes…"
            draft.session.speakerMetadata = SpeakerMetadata(count: contextSpeakers.count, speakers: contextSpeakers)
            draft.session.topicContext = topicContext
            let result = try await api.summary(for: draft, language: language)
            draft.summary = result
            draft.session.summary = result.shortSummary
            draft.session.summaryLanguage = language
            draft.session.status = .ready
            try await store.save(draft)
            detail = draft
        } catch {
            if !Task.isCancelled { errorMessage = error.localizedDescription }
        }
    }

    func sendChat() async {
        let text = chatInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var draft = detail, !text.isEmpty, !isLoading, !isChatSending else { return }
        isChatSending = true
        defer { isChatSending = false }
        do {
            let user = ChatMessage(id: UUID().uuidString, role: .user, content: text, language: language,
                                   createdAt: Date(), status: .sent)
            let answer = try await api.ask(text, about: draft, language: language)
            draft.chatMessages.append(contentsOf: [user, answer])
            try await store.save(draft)
            detail = draft
            chatInput = ""
        } catch { errorMessage = error.localizedDescription }
    }
}
