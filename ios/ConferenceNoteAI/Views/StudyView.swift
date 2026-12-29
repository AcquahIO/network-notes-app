import SwiftUI

struct StudyView: View {
    @ObservedObject var viewModel: StudyViewModel
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                header
                if viewModel.isLoading {
                    ProgressView().tint(AppColors.accent)
                }
                if let first = viewModel.sessions.first {
                    NavigationLink(destination: SessionDetailView(sessionId: first.id)) {
                        continueCard(first)
                    }
                    .buttonStyle(.plain)
                }
                if viewModel.sessions.isEmpty && !viewModel.isLoading {
                    ContentUnavailableView("No notes yet", systemImage: "book",
                        description: Text("Generate notes from a recording in Home to study them here."))
                        .foregroundColor(AppColors.textSecondary)
                }
                VStack(spacing: Spacing.md) {
                    ForEach(Array(viewModel.sessions.dropFirst().enumerated()), id: \.element.id) { index, session in
                        NavigationLink(destination: SessionDetailView(sessionId: session.id)) {
                            studyRow(session)
                                .transition(.move(edge: .leading).combined(with: .opacity))
                                .animation(.easeInOut.delay(Double(index) * 0.05), value: viewModel.sessions.count)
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
        .refreshable { await viewModel.load() }
        .alert("Study", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Study")
                .font(Typography.titleXL)
                .foregroundColor(AppColors.textPrimary)
            Text("Master what you learned.")
                .font(Typography.caption)
                .foregroundColor(AppColors.textSecondary)
        }
    }

    private func continueCard(_ session: Session) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack {
                Text("Continue studying")
                    .font(Typography.caption)
                    .foregroundColor(AppColors.textSecondary)
                Spacer()
                Text(session.displayDuration)
                    .font(Typography.caption)
                    .foregroundColor(AppColors.textSecondary)
            }
            Text(session.title)
                .font(Typography.titleM)
                .foregroundColor(AppColors.textPrimary)
            if let summary = session.summary {
                Text(summary)
                    .font(Typography.caption)
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(2)
            }
        }
        .glassPanel()
    }

    private func studyRow(_ session: Session) -> some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: "book.closed")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(AppColors.accent)
                .frame(width: 34, height: 34)
                .background(AppColors.accentMuted, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(session.title)
                    .font(Typography.callout)
                    .foregroundColor(AppColors.textPrimary)
                    .lineLimit(1)
                HStack(spacing: Spacing.md) {
                    Label("\(session.photoCount ?? 0) photos", systemImage: "camera.fill")
                    Label(session.displayDuration, systemImage: "clock")
                }
                .font(Typography.micro)
                .foregroundColor(AppColors.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(AppColors.textSecondary)
        }
        .glassPanel(cornerRadius: 18, padding: Spacing.md)
    }
}
