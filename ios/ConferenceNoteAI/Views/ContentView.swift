import SwiftUI

struct ContentView: View {
    @StateObject private var sessionListVM = SessionListViewModel()
    @StateObject private var studyVM = StudyViewModel()
    @State private var showRecorder = false

    var body: some View {
        TabView {
            NavigationStack {
                SessionListView(viewModel: sessionListVM, showRecorder: $showRecorder)
            }
            .tabItem { Label("Home", systemImage: "house.fill") }

            NavigationStack {
                StudyView(viewModel: studyVM)
            }
            .tabItem { Label("Study", systemImage: "book.fill") }
        }
        .tint(AppColors.accent)
        .toolbarBackground(AppColors.card.opacity(0.72), for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .sheet(isPresented: $showRecorder, onDismiss: {
            Task { await sessionListVM.load() }
        }) {
            RecordingSheet()
                .presentationDetents([.large])
                .presentationBackground(AppColors.background)
        }
    }
}
