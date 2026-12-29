import Foundation
import AVFoundation

@main
struct WorkerFlow {
    static func main() async throws {
        guard let url = URL(string: CommandLine.arguments[1]), url.host == "127.0.0.1" else {
            throw NotesError("Tests only run against local Miniflare.")
        }
        let api = APIClient(baseURL: url) { String(repeating: "x", count: 40) }
        let clip = FileManager.default.temporaryDirectory.appending(component: UUID().uuidString + ".m4a")
        defer { try? FileManager.default.removeItem(at: clip) }
        try makeAudio(clip)
        let session = Session(id: UUID().uuidString, title: "private title", status: .saved, durationSeconds: 92)
        var detail = SessionDetail(session: session, audio: nil, photos: [], transcript: [],
                                   summary: nil, resources: [], chatMessages: [])
        for (start, end) in [(0, 90), (90, 92)] {
            let segment = try await api.transcribe(clip, from: start, to: end)
            precondition(segment.text == "Test meeting")
            detail.appendSection(segment)
        }
        detail.summary = try await api.summary(for: detail, language: "en")
        precondition(detail.summary?.shortSummary == "A meeting")
        let answer = try await api.ask("What happened?", about: detail, language: "en")
        precondition(answer.citations?.count == 1 && answer.citations?.first?.startTimeSeconds == 90)
        print("Audio export, two uploads, notes and cited chat passed against a local Worker with mocked OpenAI.")
    }

    static func makeAudio(_ url: URL) throws {
        let file = try AVAudioFile(forWriting: url, settings: [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC), AVSampleRateKey: 24000, AVNumberOfChannelsKey: 1
        ])
        let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 24000)!
        buffer.frameLength = 24000
        buffer.floatChannelData![0].update(repeating: 0, count: 24000)
        for _ in 0..<92 { try file.write(from: buffer) }
    }
}
