import Foundation

@MainActor
class SessionListViewModel: ObservableObject {
    @Published var sessions: [Session] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            sessions = try await LocalStore.shared.listSessions()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
