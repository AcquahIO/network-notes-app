import Foundation

// Separate from the old account cache. No previous user's sessions or queued uploads
// are opened when someone launches this account-free version.
actor LocalStore {
    static let shared = LocalStore()
    private let library: URL

    init(root: URL = URL.applicationSupportDirectory) {
        library = root.appending(path: "ConferenceNoteAI/Library", directoryHint: .isDirectory)
    }

    static func mediaURL(_ name: String, folder: String) -> URL? {
        guard !name.isEmpty, !name.contains("/"), !name.contains("..") else { return nil }
        return URL.applicationSupportDirectory.appending(path: "ConferenceNoteAI")
            .appending(component: folder).appending(component: name)
    }

    private func url(_ id: String) throws -> URL {
        guard UUID(uuidString: id) != nil else { throw CocoaError(.fileReadInvalidFileName) }
        return library.appending(component: id + ".json")
    }

    func save(_ detail: SessionDetail) throws {
        try FileManager.default.createDirectory(at: library, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(detail)
        try data.write(to: url(detail.session.id), options: [.atomic, .completeFileProtection])
    }

    func load(_ id: String) throws -> SessionDetail {
        try JSONDecoder().decode(SessionDetail.self, from: Data(contentsOf: url(id)))
    }

    func listSessions() throws -> [Session] {
        guard FileManager.default.fileExists(atPath: library.path) else { return [] }
        let files = try FileManager.default.contentsOfDirectory(at: library, includingPropertiesForKeys: nil)
        return try files.filter { $0.pathExtension == "json" }
            .map { try load($0.deletingPathExtension().lastPathComponent).session }
            .sorted { ($0.startedAt ?? .distantPast) > ($1.startedAt ?? .distantPast) }
    }
}
