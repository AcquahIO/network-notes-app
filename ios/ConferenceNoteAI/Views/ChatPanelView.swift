import SwiftUI

struct ChatPanelView: View {
    let messages: [ChatMessage]
    @Binding var input: String
    let isSending: Bool
    let isOnline: Bool
    let onSend: () -> Void
    var expandsMessages = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            ConsoleSectionHeader(title: "Session Chat", subtitle: "Ask anything about this session")

            ScrollView {
                LazyVStack(alignment: .leading, spacing: Spacing.md) {
                    if messages.isEmpty {
                        emptyState
                    } else {
                        ForEach(messages) { message in
                            ChatMessageBubble(message: message)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: expandsMessages ? 280 : 220, maxHeight: expandsMessages ? .infinity : 360)

            Text("OpenAI receives your question, the overview, selected excerpts and the last two messages via Cloudflare.")
                .font(Typography.caption).foregroundColor(AppColors.textSecondary)
            if isSending { ProgressView().tint(AppColors.accent) }

            HStack(spacing: Spacing.sm) {
                TextField("Ask about this session…", text: $input, axis: .vertical)
                    .consoleTextField().disabled(isSending)
                Button(action: onSend) {
                    Image(systemName: "paperplane.fill")
                }
                .buttonStyle(ConsoleIconButtonStyle(size: 46))
                .disabled(!isOnline || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
                .opacity(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
            }

            if !isOnline {
                Text("Connect to the internet to ask a question.")
                    .font(Typography.caption)
                    .foregroundColor(AppColors.textSecondary)
            }
        }
        .glassPanel()
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Image(systemName: "message.badge.waveform")
                .font(.system(size: 28, weight: .semibold))
                .foregroundColor(AppColors.accent)
                .frame(width: 52, height: 52)
                .background(AppColors.accentMuted, in: Circle())
            Text("Start with a question about the notes, a decision, or a follow-up.")
                .font(Typography.body)
                .foregroundColor(AppColors.textPrimary)
                .lineSpacing(3)
            Text("The chat uses this session's summary and transcript for context.")
                .font(Typography.caption)
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.lg)
        .background(AppColors.cardSubtle, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct ChatMessageBubble: View {
    let message: ChatMessage

    var body: some View {
        VStack(alignment: message.role == .user ? .trailing : .leading, spacing: Spacing.sm) {
            Text(message.content)
                .font(Typography.body)
                .foregroundColor(AppColors.textPrimary)
                .padding(Spacing.md)
                .background(
                    message.role == .user
                        ? AppColors.accentMuted
                        : AppColors.cardSubtle
                )
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(AppColors.border, lineWidth: 1)
                )

            if let status = message.status, status != .sent {
                Text(statusLabel(status))
                    .font(Typography.caption)
                    .foregroundColor(AppColors.textSecondary)
            }

            if message.role == .assistant, let citations = message.citations, !citations.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text("From this session")
                        .font(Typography.caption)
                        .foregroundColor(AppColors.textSecondary)
                    ForEach(citations) { citation in
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            if let start = citation.startTimeSeconds {
                                Text("\(start)s")
                                    .font(Typography.caption)
                                    .foregroundColor(AppColors.textSecondary)
                            }
                            Text(citation.text)
                                .font(Typography.caption)
                                .foregroundColor(AppColors.textPrimary)
                        }
                        .padding(Spacing.sm)
                        .background(AppColors.cardSubtle, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }

            if message.role == .assistant, let links = message.externalLinks, !links.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text("Further reading")
                        .font(Typography.caption)
                        .foregroundColor(AppColors.textSecondary)
                    ForEach(links) { link in
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            if let title = link.title {
                                Text(title)
                                    .font(Typography.caption)
                                    .foregroundColor(AppColors.textPrimary)
                            }
                            if let url = URL(string: link.url) {
                                Link(link.url, destination: url)
                                    .font(Typography.caption)
                                    .foregroundColor(AppColors.accent)
                            } else {
                                Text(link.url)
                                    .font(Typography.caption)
                                    .foregroundColor(AppColors.accent)
                            }
                            if let note = link.note {
                                Text(note)
                                    .font(Typography.caption)
                                    .foregroundColor(AppColors.textSecondary)
                            }
                        }
                        .padding(Spacing.sm)
                        .background(AppColors.cardSubtle, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
    }

    private func statusLabel(_ status: ChatMessageStatus) -> String {
        switch status {
        case .queued: return "Queued"
        case .sending: return "Sending"
        case .failed: return "Failed"
        case .sent: return "Sent"
        }
    }
}
