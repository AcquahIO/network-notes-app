import SwiftUI

struct SessionContextSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var speakers: [SpeakerInfo]
    @Binding var topicContext: String
    @Binding var preferredLanguage: String
    let onSave: () -> Void
    let isSaving: Bool

    private let languageOptions: [(label: String, code: String)] = [
        ("Device language", ""),
        ("English", "en"),
        ("Spanish", "es"),
        ("French", "fr"),
        ("German", "de"),
        ("Portuguese", "pt"),
        ("Japanese", "ja"),
        ("Korean", "ko"),
        ("Chinese", "zh")
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.backgroundGradient().ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.lg) {
                        ConsoleSectionHeader(title: "Improve Summary", subtitle: "What would you like to focus on?")

                        focusGrid
                        speakerPanel
                        contextPanel

                        Text("OpenAI receives the transcript, speaker details and your instructions via Cloudflare.")
                            .font(Typography.caption).foregroundColor(AppColors.textSecondary)
                        Button(action: {
                            onSave()
                            dismiss()
                        }) {
                            Label(isSaving ? "Saving..." : "Regenerate", systemImage: "sparkles")
                        }
                        .buttonStyle(ConsolePrimaryButtonStyle())
                        .disabled(isSaving)
                    }
                    .padding(Spacing.xl)
                }
            }
            .navigationTitle("Improve Summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
        }
    }

    private var focusGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.md) {
            focusTile(
                title: "Make it shorter",
                subtitle: "Condense key points",
                systemImage: "scissors",
                prompt: "Condense the summary to the essential decisions and key points."
            )
            focusTile(
                title: "Make it longer",
                subtitle: "Add more detail",
                systemImage: "text.alignleft",
                prompt: "Expand the summary with more detail, context, and supporting examples."
            )
            focusTile(
                title: "More actionable",
                subtitle: "Focus on next steps",
                systemImage: "sparkles",
                prompt: "Rewrite the summary around practical next steps, owners, and action items."
            )
            focusTile(
                title: "Different tone",
                subtitle: "Adjust style",
                systemImage: "dial.low",
                prompt: "Rewrite the summary with a clearer, more polished professional tone."
            )
        }
    }

    private func focusTile(title: String, subtitle: String, systemImage: String, prompt: String) -> some View {
        Button {
            topicContext = prompt
        } label: {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(AppColors.accent)
                Text(title)
                    .font(Typography.callout)
                    .foregroundColor(AppColors.textPrimary)
                Text(subtitle)
                    .font(Typography.micro)
                    .foregroundColor(AppColors.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassPanel(cornerRadius: 18, padding: Spacing.md)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(topicContext == prompt ? AppColors.accent.opacity(0.7) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var speakerPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            ConsoleSectionHeader(title: "Speakers")
            Stepper("Number of speakers: \(speakers.count)", value: Binding(
                get: { speakers.count },
                set: { newValue in
                    if newValue > speakers.count {
                        speakers.append(SpeakerInfo(name: "", role: nil))
                    } else if newValue < speakers.count {
                        speakers.removeLast(speakers.count - newValue)
                    }
                }
            ), in: 0...12)
            .font(Typography.callout)
            .foregroundColor(AppColors.textPrimary)
            .tint(AppColors.accent)

            ForEach(speakers.indices, id: \.self) { index in
                let binding = Binding(
                    get: { speakers[index] },
                    set: { speakers[index] = $0 }
                )
                VStack(spacing: Spacing.sm) {
                    TextField(text: binding.name, prompt: Text("Name").foregroundColor(AppColors.textSecondary)) {
                        Text("Name")
                    }
                    .consoleTextField()
                    TextField(text: Binding(
                        get: { binding.wrappedValue.role ?? "" },
                        set: { binding.wrappedValue = SpeakerInfo(name: binding.wrappedValue.name, role: $0.isEmpty ? nil : $0) }
                    ), prompt: Text("Role / Title").foregroundColor(AppColors.textSecondary)) {
                        Text("Role / Title")
                    }
                    .consoleTextField()
                }
            }

            Button("Add speaker") {
                speakers.append(SpeakerInfo(name: "", role: nil))
            }
            .buttonStyle(ConsoleSecondaryButtonStyle(compact: true))
        }
        .glassPanel()
    }

    private var contextPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            ConsoleSectionHeader(title: "Context")
            TextField(text: $topicContext, prompt: Text("Custom instruction...").foregroundColor(AppColors.textSecondary), axis: .vertical) {
                Text("Topic or context")
            }
            .lineLimit(3...5)
            .consoleTextField()

            Picker("Language", selection: $preferredLanguage) {
                ForEach(languageOptions, id: \.code) { option in
                    Text(option.label).tag(option.code)
                }
            }
            .pickerStyle(.menu)
            .tint(AppColors.accent)
            .font(Typography.callout)
        }
        .glassPanel()
    }
}
