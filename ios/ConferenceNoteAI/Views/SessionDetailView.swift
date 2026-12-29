import SwiftUI
import AVKit

struct SessionDetailView: View {
    let sessionId: String
    @StateObject private var viewModel = SessionDetailViewModel()
    @StateObject private var networkMonitor = NetworkMonitor.shared
    @State private var showShareSheet = false
    @State private var showContextSheet = false
    @State private var player: AVPlayer?
    @State private var showChatSheet = false
    @State private var selectedSection: DetailSection = .summary

    private enum DetailSection: String, CaseIterable {
        case summary = "Summary"
        case transcript = "Transcript"
        case insights = "Insights"

        var anchorId: String {
            switch self {
            case .summary: return "summary"
            case .transcript: return "transcript"
            case .insights: return "insights"
            }
        }
    }

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient().ignoresSafeArea()
            if let detail = viewModel.detail {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: Spacing.xl) {
                            header(detail.session)
                            if let player {
                                VideoPlayer(player: player)
                                    .frame(height: 100)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                            if let progress = viewModel.progress {
                                HStack {
                                    ProgressView().tint(AppColors.accent)
                                    Text(progress).font(Typography.caption).foregroundColor(AppColors.textPrimary)
                                    Spacer()
                                    Button("Stop") { viewModel.cancelProcessing() }.tint(AppColors.accent)
                                }
                            }
                            if let notes = detail.summary {
                                summary(notes).id(DetailSection.summary.anchorId)
                                highlights(notes)
                            } else {
                                VStack(alignment: .leading, spacing: Spacing.md) {
                                    ConsoleSectionHeader(title: "AI notes", subtitle: "Your original is saved on this device.")
                                    Text("Tap below to send audio and transcript text through Cloudflare to OpenAI. Photos stay on this device. If processing stops, you can resume here.")
                                        .font(Typography.caption).foregroundColor(AppColors.textSecondary)
                                    Button(detail.transcript.isEmpty ? "Generate notes" : "Resume notes") {
                                        viewModel.generateNotes()
                                    }
                                    .buttonStyle(ConsolePrimaryButtonStyle())
                                    .disabled(viewModel.isLoading || !networkMonitor.isOnline || APIClient.workerURL == nil)
                                    if APIClient.workerURL == nil || !networkMonitor.isOnline {
                                        Text(APIClient.workerURL == nil ? "AI service not connected in this build." : "Connect to the internet to generate notes.")
                                            .font(Typography.caption).foregroundColor(AppColors.textSecondary)
                                    }
                                }
                                .glassPanel()
                            }
                            let unaligned = detail.photos.filter { $0.transcriptSegment == nil }
                            if !unaligned.isEmpty { transcriptPhotoStrip(unaligned) }
                            if !detail.transcript.isEmpty {
                                transcript(detail.transcript, photos: detail.photos).id(DetailSection.transcript.anchorId)
                            }
                            if let notes = detail.summary { insights(notes).id(DetailSection.insights.anchorId) }
                        }
                        .padding(Spacing.xl)
                        .padding(.top, Spacing.md)
                        .padding(.bottom, 180)
                    }
                    .refreshable { await viewModel.load(sessionId: sessionId) }
                    .safeAreaInset(edge: .top, spacing: 0) {
                        if detail.summary != nil { sectionSwitcher { scroll(to: $0, with: proxy) } }
                    }
                    .overlay(alignment: .bottomTrailing) {
                        if detail.summary != nil {
                            chatFloatingButton
                                .disabled(viewModel.isLoading)
                                .padding(.trailing, Spacing.xl)
                                .padding(.bottom, Spacing.xl)
                        }
                    }
                }
            } else if viewModel.isLoading {
                ProgressView().tint(AppColors.accent)
            } else {
                Text("No data yet").foregroundColor(AppColors.textSecondary)
            }
        }
        .task {
            await viewModel.load(sessionId: sessionId)
            if let audio = viewModel.detail?.audio, let url = LocalStore.mediaURL(audio.fileUrl, folder: "Recordings") {
                player = AVPlayer(url: url)
            }
        }
        .onDisappear { player?.pause() }
        .navigationBarBackButtonHidden(viewModel.isLoading || viewModel.isChatSending)
        .sheet(item: $viewModel.selectedPhoto) { photo in
            PhotoFullscreenView(photo: photo)
        }
        .sheet(isPresented: $showShareSheet) {
            if let detail = viewModel.detail {
                ShareSheetView(detail: detail)
            }
        }
        .sheet(isPresented: $showContextSheet) {
            SessionContextSheet(
                speakers: $viewModel.contextSpeakers,
                topicContext: $viewModel.topicContext,
                preferredLanguage: $viewModel.preferredLanguage,
                onSave: { viewModel.generateNotes() },
                isSaving: viewModel.isLoading
            )
        }
        .sheet(isPresented: $showChatSheet) {
            chatSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(AppColors.background)
        }
        .alert("Session", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "Something went wrong. Please try again.")
        }
    }

    private func scroll(to section: DetailSection, with proxy: ScrollViewProxy) {
        selectedSection = section
        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
            proxy.scrollTo(section.anchorId, anchor: .top)
        }
    }

    private func header(_ session: Session) -> some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            HStack(alignment: .top, spacing: Spacing.md) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(session.title)
                        .font(Typography.titleL)
                        .foregroundColor(AppColors.textPrimary)
                        .lineLimit(2)
                    HStack(spacing: Spacing.sm) {
                        Label(session.startedAt?.formatted(date: .abbreviated, time: .shortened) ?? "Today", systemImage: "calendar")
                        Text("•")
                        Text(session.displayDuration)
                    }
                    .font(Typography.caption)
                    .foregroundColor(AppColors.textSecondary)
                }
                Spacer()
                StatusBadge(status: session.status)
            }
            HStack(spacing: Spacing.sm) {
                actionButton(title: "Share", systemImage: "square.and.arrow.up", action: { showShareSheet = true })
                if session.status == .ready {
                    actionButton(title: "Improve", systemImage: "sparkles", action: { showContextSheet = true })
                        .disabled(viewModel.isLoading || viewModel.isChatSending)
                }
            }
        }
    }

    private func sectionSwitcher(scrollTo: @escaping (DetailSection) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                ForEach(DetailSection.allCases, id: \.self) { section in
                    Button {
                        scrollTo(section)
                    } label: {
                        ConsoleChip(title: section.rawValue, isSelected: selectedSection == section, compact: true)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.sm)
        .background(alignment: .top) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            AppColors.background.opacity(0.99),
                            Color(hex: "#2B1A1B").opacity(0.97)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .ignoresSafeArea(edges: .horizontal)
                .ignoresSafeArea(edges: .top)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(AppColors.border.opacity(0.7))
                .frame(height: 1)
        }
    }

    private func actionButton(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
        }
        .buttonStyle(ConsoleSecondaryButtonStyle(compact: true))
    }

    private var chatFloatingButton: some View {
        Button {
            showChatSheet = true
        } label: {
            Image(systemName: "message.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(AppColors.background)
                .frame(width: 58, height: 58)
                .background(AppColors.accent, in: Circle())
                .overlay(Circle().stroke(AppColors.textPrimary.opacity(0.18), lineWidth: 1))
                .shadow(color: AppColors.shadow, radius: 22, x: 0, y: 14)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open session chat")
    }

    private var chatSheet: some View {
        NavigationStack {
            ZStack {
                AppTheme.backgroundGradient().ignoresSafeArea()
                ChatPanelView(
                    messages: viewModel.detail?.chatMessages ?? [],
                    input: $viewModel.chatInput,
                    isSending: viewModel.isChatSending,
                    isOnline: networkMonitor.isOnline,
                    onSend: { Task { await viewModel.sendChat() } },
                    expandsMessages: true
                )
                .padding(Spacing.xl)
            }
            .alert("Chat", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(viewModel.errorMessage ?? "") }
            .navigationTitle("Session Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { showChatSheet = false }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
        }
    }

    private func summary(_ summary: Summary?) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            ConsoleSectionHeader(title: "Summary", subtitle: "AI-generated notes from this recording")
            if let summary {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(summary.shortSummary)
                        .font(Typography.body)
                        .foregroundColor(AppColors.textPrimary)
                        .lineSpacing(3)
                    DisclosureGroup("Detailed notes") {
                        Text(summary.detailedSummary).font(Typography.body)
                    }.foregroundColor(AppColors.textPrimary)
                    Divider().overlay(AppColors.border)
                    Text("Key Takeaways")
                        .font(Typography.callout)
                        .foregroundColor(AppColors.textSecondary)
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        ForEach(summary.keyPointsJson, id: \.self) { point in
                            bulletRow(point, systemImage: "sparkles")
                        }
                    }
                }
                .glassPanel()
            } else {
                ProcessingStateView()
            }
        }
    }

    private func insights(_ summary: Summary?) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            ConsoleSectionHeader(title: "Insights", subtitle: "Actionable themes and next steps")
            if let summary {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    if !summary.actionItemsJson.isEmpty {
                        insightBlock(title: "Next Actions", systemImage: "checkmark.circle.fill", items: summary.actionItemsJson)
                    }

                    if let highlights = summary.highlightsJson, !highlights.isEmpty {
                        insightBlock(title: "Important Signals", systemImage: "star.fill", items: highlights)
                    }

                    if !summary.keyPointsJson.isEmpty {
                        VStack(alignment: .leading, spacing: Spacing.sm) {
                            Label("Themes", systemImage: "point.3.connected.trianglepath.dotted")
                                .font(Typography.callout)
                                .foregroundColor(AppColors.textPrimary)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.sm) {
                                ForEach(summary.keyPointsJson.prefix(4), id: \.self) { point in
                                    Text(point)
                                        .font(Typography.caption)
                                        .foregroundColor(AppColors.textPrimary)
                                        .lineLimit(3)
                                        .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
                                        .padding(Spacing.md)
                                        .background(AppColors.cardSubtle, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                            }
                        }
                    }
                }
                .glassPanel()
            } else {
                ProcessingStateView()
            }
        }
    }

    private func insightBlock(title: String, systemImage: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Label(title, systemImage: systemImage)
                .font(Typography.callout)
                .foregroundColor(AppColors.textPrimary)
            VStack(alignment: .leading, spacing: Spacing.sm) {
                ForEach(items.prefix(4), id: \.self) { item in
                    bulletRow(item, systemImage: systemImage)
                }
            }
        }
    }

    private func highlights(_ summary: Summary?) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("3 Key Highlights")
                .font(Typography.titleM)
                .foregroundColor(AppColors.textPrimary)
            if let highlights = summary?.highlightsJson, !highlights.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    ForEach(highlights, id: \.self) { highlight in
                        bulletRow(highlight, systemImage: "star.fill")
                    }
                }
                .glassPanel()
            } else if summary != nil {
                Text("Highlights are not available yet.")
                    .font(Typography.caption)
                    .foregroundColor(AppColors.textSecondary)
            } else {
                ProcessingStateView()
            }
        }
    }

    private func transcript(_ segments: [TranscriptSegment], photos: [PhotoAsset]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Text("Transcript")
                .font(Typography.titleM)
                .foregroundColor(AppColors.textPrimary)
            if segments.isEmpty {
                ProcessingStateView()
            } else {
                VStack(alignment: .leading, spacing: Spacing.md) {
                    ForEach(segments) { segment in
                        let related = photos
                            .filter { $0.transcriptSegment?.id == segment.id }
                            .sorted { $0.takenAtOffsetSeconds < $1.takenAtOffsetSeconds }
                        transcriptSegmentCard(segment, photos: related)
                    }
                }
            }
        }
    }

    private func transcriptSegmentCard(_ segment: TranscriptSegment, photos: [PhotoAsset]) -> some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            VStack(spacing: Spacing.sm) {
                Text(timeLabel(segment.startTimeSeconds))
                    .font(Typography.micro)
                    .foregroundColor(AppColors.background)
                    .padding(.horizontal, Spacing.sm)
                    .padding(.vertical, Spacing.xs)
                    .background(AppColors.accent, in: Capsule())
                Rectangle()
                    .fill(AppColors.border.opacity(0.8))
                    .frame(width: 1)
                    .frame(maxHeight: .infinity)
            }
            VStack(alignment: .leading, spacing: Spacing.md) {
                Text(segment.text)
                    .font(Typography.body)
                    .foregroundColor(AppColors.textPrimary)
                    .lineSpacing(3)
                if !photos.isEmpty {
                    transcriptPhotoStrip(photos)
                }
            }
        }
        .glassPanel(cornerRadius: 18)
    }

    @ViewBuilder
    private func transcriptPhotoStrip(_ photos: [PhotoAsset]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Label(photos.count == 1 ? "Captured slide" : "\(photos.count) captured slides", systemImage: "photo.on.rectangle")
                .font(Typography.caption)
                .foregroundColor(AppColors.textSecondary)
            if photos.count == 1, let photo = photos.first {
                transcriptPhotoButton(photo, width: nil, height: 132)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.sm) {
                        ForEach(photos) { photo in
                            transcriptPhotoButton(photo, width: 178, height: 112)
                        }
                    }
                    .padding(.vertical, 1)
                }
            }
        }
    }

    private func transcriptPhotoButton(_ photo: PhotoAsset, width: CGFloat?, height: CGFloat) -> some View {
        Button {
            withAnimation(.spring()) { viewModel.selectedPhoto = photo }
        } label: {
            ZStack(alignment: .bottomLeading) {
                PhotoAssetImageView(fileUrl: photo.fileUrl, scaling: .fill)
                    .frame(width: width, height: height)
                    .frame(maxWidth: width == nil ? .infinity : nil)
                    .clipped()
                LinearGradient(
                    colors: [.clear, Color.black.opacity(0.58)],
                    startPoint: .center,
                    endPoint: .bottom
                )
                HStack(spacing: Spacing.xs) {
                    Image(systemName: "camera.fill")
                    Text("Captured at \(timeLabel(photo.takenAtOffsetSeconds))")
                }
                .font(Typography.micro)
                .foregroundColor(.white)
                .padding(Spacing.sm)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppColors.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func timeLabel(_ seconds: Int) -> String {
        if seconds < 60 {
            return "\(seconds)s"
        }
        return "\(seconds / 60)m \(seconds % 60)s"
    }

    private func bulletRow(_ text: String, systemImage: String) -> some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(AppColors.accent)
                .frame(width: 18, height: 18)
                .background(AppColors.accentMuted, in: Circle())
            Text(text)
                .font(Typography.body)
                .foregroundColor(AppColors.textPrimary)
                .lineSpacing(2)
        }
    }

    private func resources(_ resources: [ResourceLink]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Resources")
                .font(Typography.titleM)
                .foregroundColor(AppColors.textPrimary)
            ForEach(resources) { resource in
                ResourceCard(resource: resource)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
    }
}

struct ProcessingStateView: View {
    var body: some View {
        HStack(spacing: Spacing.md) {
            ProgressView().tint(AppColors.accent)
            VStack(alignment: .leading) {
                Text("Processing your notes…")
                    .font(Typography.callout)
                    .foregroundColor(AppColors.textPrimary)
                Text("Transcribing audio, aligning photos, generating summary")
                    .foregroundColor(AppColors.textSecondary)
                    .font(Typography.caption)
            }
        }
        .glassPanel()
    }
}
