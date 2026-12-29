import SwiftUI

struct SessionCardView: View {
    let session: Session

    var body: some View {
        HStack(spacing: Spacing.md) {
            ZStack {
                Circle()
                    .fill(AppColors.accentMuted)
                    .frame(width: 34, height: 34)
                Image(systemName: "waveform")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppColors.accent)
            }
            VStack(alignment: .leading, spacing: Spacing.xs) {
                HStack(spacing: Spacing.sm) {
                    Text(session.title)
                        .font(Typography.callout)
                        .foregroundColor(AppColors.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    StatusBadge(status: session.status)
                }
                if let syncState = session.syncState, syncState != .ready {
                    Text(syncState.label)
                        .font(Typography.micro)
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(1)
                }
                HStack(spacing: Spacing.md) {
                    Label(session.startedAt?.formatted(date: .abbreviated, time: .shortened) ?? "--", systemImage: "calendar")
                    Label(session.displayDuration, systemImage: "clock")
                }
                .font(Typography.micro)
                .foregroundColor(AppColors.textSecondary)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(AppColors.textSecondary.opacity(0.8))
        }
        .glassPanel(cornerRadius: 18, padding: Spacing.md)
    }
}

struct StatusBadge: View {
    let status: SessionStatus
    var body: some View {
        let text: String
        let color: Color
        switch status {
        case .saved: text = "On device"; color = AppColors.accent
        case .recording: text = "Recording"; color = AppColors.destructive
        case .processing: text = "Processing"; color = AppColors.accent.opacity(0.62)
        case .ready: text = "Ready"; color = AppColors.accent
        case .failed: text = "Failed"; color = AppColors.destructive
        }
        return Text(text)
            .font(Typography.micro)
            .foregroundColor(AppColors.background)
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.xs)
            .background(color.opacity(0.9), in: Capsule())
    }
}
