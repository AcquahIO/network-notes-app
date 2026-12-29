import SwiftUI

struct SessionListView: View {
    @ObservedObject var viewModel: SessionListViewModel
    @Binding var showRecorder: Bool
    @State private var searchText = ""
    @State private var selectedFilter = "All"

    @State private var showSettings = false
    private let filters = ["All", "On device", "Ready"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                header
                searchBar
                filterChips
                if viewModel.sessions.isEmpty && !viewModel.isLoading {
                    ContentUnavailableView("No sessions yet", systemImage: "waveform",
                                           description: Text("Tap + to record. Audio and slides are saved on this device."))
                        .foregroundColor(AppColors.textSecondary)
                }
                if viewModel.isLoading {
                    ProgressView().tint(AppColors.accent)
                }
                VStack(spacing: Spacing.md) {
                    ForEach(Array(filteredSessions.enumerated()), id: \.element.id) { index, session in
                        NavigationLink(destination: SessionDetailView(sessionId: session.id)) {
                            SessionCardView(session: session)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                                .animation(.easeOut.delay(Double(index) * 0.04), value: filteredSessions.count)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(Spacing.xl)
            .padding(.bottom, 96)
        }
        .background(AppTheme.backgroundGradient().ignoresSafeArea())
        .task { await viewModel.load() }
        .sheet(isPresented: $showSettings) { AISettings() }
        .refreshable { await viewModel.load() }
        .alert("Sessions", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var filteredSessions: [Session] {
        viewModel.sessions.filter { session in
            let matchesSearch = searchText.isEmpty || session.title.localizedCaseInsensitiveContains(searchText)
            let matchesFilter: Bool
            switch selectedFilter {
            case "Ready": matchesFilter = session.status == .ready
            case "On device": matchesFilter = session.status == .saved
            default: matchesFilter = true
            }
            return matchesSearch && matchesFilter
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("My Sessions")
                    .font(Typography.titleXL)
                    .foregroundColor(AppColors.textPrimary)
                Text("Review recordings, slides, and AI notes.")
                    .font(Typography.caption)
                    .foregroundColor(AppColors.textSecondary)
            }
            Spacer()
            Button { showSettings = true } label: { Image(systemName: "gearshape") }
                .buttonStyle(ConsoleIconButtonStyle(size: 38))
                .accessibilityLabel("AI settings")
            Button(action: { withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { showRecorder = true } }) {
                Image(systemName: "plus")
            }
            .buttonStyle(ConsoleIconButtonStyle(size: 44))
            .accessibilityLabel("Add")
        }
    }

    private var searchBar: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(AppColors.textSecondary)
            TextField(text: $searchText, prompt: Text("Search sessions").foregroundColor(AppColors.textSecondary)) {
                Text("Search sessions")
            }
            .font(Typography.callout)
            .foregroundColor(AppColors.textPrimary)
            .textInputAutocapitalization(.never)
            Spacer(minLength: 0)
            Image(systemName: "line.3.horizontal.decrease")
                .foregroundColor(AppColors.textSecondary)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppColors.cardSubtle)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(AppColors.border, lineWidth: 1)
                )
        )
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                ForEach(filters, id: \.self) { filter in
                    Button(action: { selectedFilter = filter }) {
                        ConsoleChip(title: filter, isSelected: selectedFilter == filter)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct AISettings: View {
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var failed = false

    var body: some View {
        NavigationStack {
            Form {
                Section("On this device") {
                    Text("Recordings, slides, transcripts, notes and chats are saved in this app. Export anything you need to keep before deleting the app.")
                }
                Section("AI processing") {
                    Text("Generating notes sends audio and text to OpenAI through Cloudflare. Chat sends selected text. OpenAI may retain content for abuse monitoring.")
                    if APIClient.workerURL != nil {
                        SecureField("Private access code", text: $code)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                        Button("Save code") {
                            let value = code.trimmingCharacters(in: .whitespacesAndNewlines)
                            KeychainStorage.shared.save(token: value, for: APIClient.codeKey)
                            failed = KeychainStorage.shared.loadToken(for: APIClient.codeKey) != value
                            if !failed { dismiss() }
                        }.disabled(code.trimmingCharacters(in: .whitespacesAndNewlines).count < 32 || code.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("sk-"))
                        if failed { Text("Unable to save code.") }
                        Button("Forget code", role: .destructive) {
                            KeychainStorage.shared.deleteToken(for: APIClient.codeKey)
                            dismiss()
                        }
                    } else {
                        Text("The private AI service is not connected in this build.")
                    }
                }
            }
            .navigationTitle("AI settings")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
