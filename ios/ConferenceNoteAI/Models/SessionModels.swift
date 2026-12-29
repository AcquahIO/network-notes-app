import Foundation

enum SessionStatus: String, Codable { case saved, recording, processing, ready, failed }

enum SyncState: String, Codable {
    case recordedPendingUpload
    case uploadedPendingTranscription
    case transcribedPendingSummary
    case ready
    case error

    var label: String {
        switch self {
        case .recordedPendingUpload: return "Recorded (pending upload)"
        case .uploadedPendingTranscription: return "Uploaded (pending transcription)"
        case .transcribedPendingSummary: return "Transcribed (pending summary)"
        case .ready: return "Ready"
        case .error: return "Error (tap to retry)"
        }
    }
}

struct Session: Identifiable, Codable {
    let id: String
    var title: String
    var status: SessionStatus
    var startedAt: Date?
    var endedAt: Date?
    var durationSeconds: Int?
    var photoCount: Int?
    var resourceCount: Int?
    var summary: String?
    var transcriptLanguage: String?
    var summaryLanguage: String?
    var speakerMetadata: SpeakerMetadata?
    var topicContext: String?
    var sharedFromSessionId: String?
    var syncState: SyncState? = nil

    var displayDuration: String {
        guard let durationSeconds else { return "--:--" }
        let minutes = durationSeconds / 60
        let seconds = durationSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case status
        case startedAt = "started_at"
        case endedAt = "ended_at"
        case durationSeconds = "duration_seconds"
        case photoCount = "photo_count"
        case resourceCount = "resource_count"
        case summary
        case transcriptLanguage = "transcript_language"
        case summaryLanguage = "summary_language"
        case speakerMetadata = "speaker_metadata_json"
        case topicContext = "topic_context"
        case sharedFromSessionId = "shared_from_session_id"
    }
}

struct AudioRecording: Codable {
    let id: String
    let fileUrl: String
    let durationSeconds: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case fileUrl = "file_url"
        case durationSeconds = "duration_seconds"
    }
}

struct PhotoAsset: Identifiable, Codable {
    let id: String
    let fileUrl: String
    let takenAtOffsetSeconds: Int
    let ocrText: String?
    var transcriptSegment: TranscriptSegment?

    enum CodingKeys: String, CodingKey {
        case id
        case fileUrl = "file_url"
        case takenAtOffsetSeconds = "taken_at_offset_seconds"
        case ocrText = "ocr_text"
        case transcriptSegment = "transcript_segment"
    }
}

struct TranscriptSegment: Identifiable, Codable {
    let id: String
    let startTimeSeconds: Int
    let endTimeSeconds: Int
    let text: String

    enum CodingKeys: String, CodingKey {
        case id
        case startTimeSeconds = "start_time_seconds"
        case endTimeSeconds = "end_time_seconds"
        case text
    }
}

struct Summary: Codable {
    let shortSummary: String
    let detailedSummary: String
    let keyPointsJson: [String]
    let actionItemsJson: [String]
    let highlightsJson: [String]?
    let language: String?

    enum CodingKeys: String, CodingKey {
        case shortSummary = "short_summary"
        case detailedSummary = "detailed_summary"
        case keyPointsJson = "key_points_json"
        case actionItemsJson = "action_items_json"
        case highlightsJson = "highlights_json"
        case language
    }

    enum AlternateCodingKeys: String, CodingKey {
        case keyPoints = "key_points"
        case actionItems = "action_items"
        case highlights
    }

    // Preserve a memberwise-style initializer for callers constructing summaries in code (e.g., demo mode)
    init(
        shortSummary: String,
        detailedSummary: String,
        keyPointsJson: [String],
        actionItemsJson: [String],
        highlightsJson: [String]? = nil,
        language: String? = nil
    ) {
        self.shortSummary = shortSummary
        self.detailedSummary = detailedSummary
        self.keyPointsJson = keyPointsJson
        self.actionItemsJson = actionItemsJson
        self.highlightsJson = highlightsJson
        self.language = language
    }

    // Robust decoding: default missing values instead of failing the entire decode
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let alternate = try decoder.container(keyedBy: AlternateCodingKeys.self)
        self.shortSummary = try container.decodeIfPresent(String.self, forKey: .shortSummary) ?? ""
        self.detailedSummary = try container.decodeIfPresent(String.self, forKey: .detailedSummary) ?? ""
        self.keyPointsJson = try container.decodeIfPresent([String].self, forKey: .keyPointsJson)
            ?? alternate.decodeIfPresent([String].self, forKey: .keyPoints)
            ?? []
        self.actionItemsJson = try container.decodeIfPresent([String].self, forKey: .actionItemsJson)
            ?? alternate.decodeIfPresent([String].self, forKey: .actionItems)
            ?? []
        self.highlightsJson = try container.decodeIfPresent([String].self, forKey: .highlightsJson)
            ?? alternate.decodeIfPresent([String].self, forKey: .highlights)
        self.language = try container.decodeIfPresent(String.self, forKey: .language)
    }
}

struct ResourceLink: Identifiable, Codable {
    let id: String
    let title: String
    let url: String
    let sourceName: String?
    let description: String?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case url
        case sourceName = "source_name"
        case description
    }
}

struct SessionDetail: Codable {
    var session: Session
    let audio: AudioRecording?
    var photos: [PhotoAsset]
    var transcript: [TranscriptSegment]
    var summary: Summary?
    let resources: [ResourceLink]
    var chatMessages: [ChatMessage]

    enum CodingKeys: String, CodingKey {
        case session
        case audio
        case photos
        case transcript
        case summary
        case resources
        case chatMessages = "chat_messages"
    }
}

struct AuthResponse: Codable {
    let token: String
    let user: User
}

struct User: Codable { let id: String; let email: String }

struct SpeakerMetadata: Codable {
    var count: Int?
    var speakers: [SpeakerInfo]

    init(count: Int? = nil, speakers: [SpeakerInfo] = []) {
        self.count = count
        self.speakers = speakers
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        count = try container.decodeIfPresent(Int.self, forKey: .count)
        speakers = try container.decodeIfPresent([SpeakerInfo].self, forKey: .speakers) ?? []
    }
}

struct SpeakerInfo: Codable, Identifiable {
    var id: String { name + (role ?? "") }
    var name: String
    var role: String?
}

enum ChatRole: String, Codable { case user, assistant }

enum ChatMessageStatus: String, Codable {
    case queued
    case sending
    case sent
    case failed
}

struct Citation: Codable, Identifiable {
    var id: String {
        chunkId ?? "\(startTimeSeconds ?? -1)-\(endTimeSeconds ?? -1)-\(text.prefix(48))"
    }
    let chunkId: String?
    let startTimeSeconds: Int?
    let endTimeSeconds: Int?
    let text: String

    enum CodingKeys: String, CodingKey {
        case chunkId = "chunk_id"
        case startTimeSeconds = "start_time_seconds"
        case endTimeSeconds = "end_time_seconds"
        case text
    }
}

struct ExternalLink: Codable, Identifiable {
    var id: String { url }
    let title: String?
    let url: String
    let note: String?
}

struct ChatMessage: Identifiable, Codable {
    let id: String
    let role: ChatRole
    var content: String
    var citations: [Citation]?
    var externalLinks: [ExternalLink]?
    var language: String?
    var createdAt: Date?
    var status: ChatMessageStatus? = nil

    enum CodingKeys: String, CodingKey {
        case id
        case role
        case content
        case citations = "citations_json"
        case externalLinks = "external_links_json"
        case language
        case createdAt = "created_at"
    }
}

struct ShareLinkResponse: Codable {
    let shareToken: String
    let shareLink: String
    let scope: String

    enum CodingKeys: String, CodingKey {
        case shareToken = "share_token"
        case shareLink = "share_link"
        case scope
    }
}

struct ShareRecord: Codable {
    let id: String
    let sessionId: String
    let shareToken: String
    let scope: String
    let createdAt: Date?
    let expiresAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case sessionId = "session_id"
        case shareToken = "share_token"
        case scope
        case createdAt = "created_at"
        case expiresAt = "expires_at"
    }
}

struct SharePayload: Codable {
    let share: ShareRecord
    let session: Session
    var summary: Summary?
    var transcript: [TranscriptSegment]
    let resources: [ResourceLink]
    let externalLinks: [ExternalLink]

    enum CodingKeys: String, CodingKey {
        case share
        case session
        case summary
        case transcript
        case resources
        case externalLinks = "external_links"
    }
}

extension SessionDetail {
    // Rank on device. Never send the library, original photos, slide text or full chat history.
    func relevantSections(for question: String) -> [TranscriptSegment] {
        func words(_ text: String) -> Set<Substring> {
            Set(text.lowercased().split { !$0.isLetter && !$0.isNumber }.filter { $0.count > 2 })
        }
        let terms = words(question)
        let scored = transcript.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .map { ($0, words($0.text).intersection(terms).count) }
        let ranked = scored.sorted { a, b in
            a.1 == b.1 ? a.0.startTimeSeconds < b.0.startTimeSeconds : a.1 > b.1
        }
        return ranked.prefix(6).map { $0.0 }.sorted { $0.startTimeSeconds < $1.startTimeSeconds }
    }

    mutating func appendSection(_ section: TranscriptSegment) {
        transcript.append(section)
        for index in photos.indices where photos[index].transcriptSegment == nil {
            let offset = photos[index].takenAtOffsetSeconds
            if offset >= section.startTimeSeconds && (offset < section.endTimeSeconds || section.endTimeSeconds == session.durationSeconds) {
                photos[index].transcriptSegment = section
            }
        }
    }
}
