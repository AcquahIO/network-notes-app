@MainActor
final class StudyViewModel: SessionListViewModel {
    override func load() async {
        await super.load()
        sessions = sessions.filter { $0.status == .ready }
    }
}
