import Foundation
import AVFoundation

struct NotesError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

// Only the beta access code belongs on the device. The OpenAI key lives in Workers.
final class APIClient: NSObject, URLSessionTaskDelegate {
    static let shared = APIClient(baseURL: workerURL) {
        KeychainStorage.shared.loadToken(for: APIClient.codeKey)
    }
    private let baseURL: URL?
    private let accessCode: @Sendable () -> String?

    init(baseURL: URL?, accessCode: @escaping @Sendable () -> String?) {
        self.baseURL = baseURL
        self.accessCode = accessCode
    }

    static let codeKey = "NetworkNotes.worker.access"
    static var workerURL: URL? {
        guard let host = Bundle.main.object(forInfoDictionaryKey: "WORKER_HOST") as? String,
              host.range(of: #"^[a-z0-9-]+\.[a-z0-9-]+\.workers\.dev$"#, options: .regularExpression) != nil
        else { return nil }
        return URL(string: "https://" + host)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                    completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }

    private func post<T: Decodable>(_ route: String, data: Data) async throws -> T {
        try Task.checkCancellation()
        guard let base = baseURL else { throw NotesError("The private AI service is not connected in this build.") }
        guard let code = accessCode(), code.count >= 32 else {
            throw NotesError("Enter your private access code in Home settings first.")
        }
        var request = URLRequest(url: base.appending(component: route), timeoutInterval: 180)
        request.httpMethod = "POST"
        request.setValue("Bearer " + code, forHTTPHeaderField: "Authorization")
        request.setValue(route == "transcribe" ? "audio/mp4" : "application/json", forHTTPHeaderField: "Content-Type")
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        let client = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        defer { client.finishTasksAndInvalidate() }
        let (result, response) = try await client.upload(for: request, from: data)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            let message = try? JSONDecoder().decode([String: String].self, from: result)["message"]
            throw NotesError(message ?? "Could not process your notes. Please try again.")
        }
        return try JSONDecoder().decode(T.self, from: result)
    }

    // Export standalone, playable M4A sections. Never cut compressed audio by byte offset.
    func transcribe(_ url: URL, from start: Int, to end: Int) async throws -> TranscriptSegment {
        let asset = AVURLAsset(url: url)
        guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            throw NotesError("Cannot read this recording.")
        }
        let clip = FileManager.default.temporaryDirectory.appending(component: UUID().uuidString + ".m4a")
        defer { try? FileManager.default.removeItem(at: clip) }
        export.timeRange = CMTimeRange(start: CMTime(seconds: Double(start), preferredTimescale: 600),
                                       duration: CMTime(seconds: Double(end - start), preferredTimescale: 600))
        if #available(iOS 18, macOS 15, *) {
            try await export.export(to: clip, as: .m4a)
        } else {
            export.outputURL = clip
            export.outputFileType = .m4a
            await export.export()
            guard export.status == .completed else { throw export.error ?? NotesError("Cannot prepare this recording.") }
        }
        struct Result: Decodable { let text: String }
        let response: Result = try await post("transcribe", data: Data(contentsOf: clip))
        return TranscriptSegment(id: UUID().uuidString, startTimeSeconds: start, endTimeSeconds: end, text: response.text)
    }

    func summary(for detail: SessionDetail, language: String) async throws -> Summary {
        struct Input: Encodable {
            let language: String
            let excerpts: [String]
            let speakers: [SpeakerInfo]?
            let focus: String?
        }
        let text = detail.transcript.map(\.text).filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !text.isEmpty else { throw NotesError("No speech was detected in the recording.") }
        let input = Input(language: language, excerpts: text, speakers: detail.session.speakerMetadata?.speakers,
                          focus: detail.session.topicContext)
        let result: Summary = try await post("summary", data: JSONEncoder().encode(input))
        guard !result.shortSummary.isEmpty else { throw NotesError("The summary was empty. Please retry.") }
        return result
    }

    func ask(_ question: String, about detail: SessionDetail, language: String) async throws -> ChatMessage {
        struct Input: Encodable {
            let language, question: String
            let overview: String?
            let excerpts, recentTurns: [String]
        }
        struct Answer: Decodable { let answer: String; let sources: [Int] }
        let sections = detail.relevantSections(for: question)
        let input = Input(language: language, question: question, overview: detail.summary?.shortSummary,
                          excerpts: sections.map(\.text),
                          recentTurns: detail.chatMessages.suffix(2).map { $0.role.rawValue + " " + $0.content })
        let result: Answer = try await post("chat", data: JSONEncoder().encode(input))
        let citations = Set(result.sources).sorted().compactMap { i -> Citation? in
            guard sections.indices.contains(i) else { return nil }
            let section = sections[i]
            return Citation(chunkId: section.id, startTimeSeconds: section.startTimeSeconds,
                            endTimeSeconds: section.endTimeSeconds, text: String(section.text.prefix(320)))
        }
        return ChatMessage(id: UUID().uuidString, role: .assistant, content: result.answer,
                           citations: citations, language: language, createdAt: Date(), status: .sent)
    }
}
