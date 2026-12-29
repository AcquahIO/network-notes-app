import SwiftUI
import UIKit

struct RecordingSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @StateObject private var viewModel = RecordingViewModel()
    @StateObject private var networkMonitor = NetworkMonitor.shared
    @State private var showCamera = false

    private var keepOpen: Bool {
        viewModel.isRecording || viewModel.isProcessing || viewModel.hasUnsavedRecording
    }

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient().ignoresSafeArea()
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    sheetHeader
                    sessionTitleField
                    recordingMeta
                    recorderConsole
                    photoStrip
                    Spacer(minLength: 0)
                    Button("Close") { dismiss() }.disabled(keepOpen)
                        .font(Typography.caption)
                        .foregroundColor(AppColors.textSecondary)
                        .padding(.bottom, Spacing.lg)
                }
                .padding(Spacing.xl)
            }
        }
        .interactiveDismissDisabled(keepOpen)
        .fullScreenCover(isPresented: $showCamera) {
            CameraCaptureView { image in
                Task { await viewModel.addCapturedPhoto(image: image) }
            }
        }
        .alert("Recording", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
            if viewModel.showMicrophoneSettings, let url = URL(string: UIApplication.openSettingsURLString) {
                Button("Open Settings") { openURL(url) }
            }
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var sheetHeader: some View {
        HStack(alignment: .center) {
            Button(action: { dismiss() }) {
                Image(systemName: "xmark")
            }
            .buttonStyle(ConsoleIconButtonStyle(size: 38))
            .disabled(keepOpen)
            Spacer()
            VStack(spacing: Spacing.xs) {
                Text("New Session")
                    .font(Typography.titleM)
                    .foregroundColor(AppColors.textPrimary)
                Text(viewModel.isRecording ? "Recording in progress" : "Everything ready to record")
                    .font(Typography.micro)
                    .foregroundColor(AppColors.textSecondary)
            }
            Spacer()
            Image(systemName: "slider.horizontal.3")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
                .frame(width: 38, height: 38)
                .background(AppColors.cardSubtle, in: Circle())
        }
    }

    private var sessionTitleField: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Session title")
                .font(Typography.micro)
                .foregroundColor(AppColors.textSecondary)
                .textCase(.uppercase)
            TextField(text: $viewModel.sessionTitle, prompt: Text("Untitled recording").foregroundColor(AppColors.textSecondary)) {
                Text("Session title")
            }
            .consoleTextField()
        }
    }

    private var recordingMeta: some View {
        VStack(spacing: Spacing.sm) {
            metaRow(title: "Source", value: "Microphone")
            metaRow(title: "Quality", value: "AAC · 24 kHz")
            metaRow(title: "Save to", value: "This device")
            if !networkMonitor.isOnline {
                Text("Offline. You can generate AI notes when connected.")
                    .font(Typography.caption)
                    .foregroundColor(AppColors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .glassPanel(cornerRadius: 18, padding: Spacing.md)
    }

    private func metaRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(Typography.caption)
                .foregroundColor(AppColors.textSecondary)
            Spacer()
            Text(value)
                .font(Typography.caption)
                .foregroundColor(AppColors.textPrimary)
        }
    }

    private var recorderConsole: some View {
        VStack(spacing: Spacing.lg) {
            AudioWaveform(isRecording: viewModel.isRecording)
                .frame(height: 72)
                .padding(.horizontal, Spacing.sm)

            Text(viewModel.elapsedString)
                .font(.system(size: 30, weight: .medium, design: .rounded))
                .foregroundColor(AppColors.textPrimary)
                .monospacedDigit()

            Text(viewModel.hasUnsavedRecording ? "Tap to retry saving" : viewModel.isRecording ? "Tap to stop and save" : "Ready to record")
                .font(Typography.caption)
                .foregroundColor(AppColors.textSecondary)

            HStack(spacing: Spacing.xl) {
                Button(action: { Task { await capturePhoto() } }) {
                    Image(systemName: "camera.fill")
                }
                .buttonStyle(ConsoleIconButtonStyle(size: 48))
                .opacity(viewModel.isRecording ? 1.0 : 0.45)
                .accessibilityLabel("Capture slide photo")
                .disabled(!viewModel.isRecording)

                Button(action: { Task { await toggleRecording() } }) {
                    recordButton
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isProcessing)
                .accessibilityLabel(viewModel.hasUnsavedRecording ? "Retry saving" : viewModel.isRecording ? "Stop recording" : "Start recording")

                Image(systemName: "bookmark")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(AppColors.textSecondary)
                    .frame(width: 48, height: 48)
                    .background(AppColors.cardSubtle, in: Circle())
                    .overlay(Circle().stroke(AppColors.border, lineWidth: 1))
                .opacity(viewModel.isRecording ? 1.0 : 0.45)
            }
        }
        .padding(.top, Spacing.md)
    }

    private var recordButton: some View {
        ZStack {
            Circle()
                .fill(viewModel.isRecording ? AppColors.destructive : AppColors.accent)
                .frame(width: 74, height: 74)
                .shadow(color: AppColors.shadow, radius: 18, x: 0, y: 12)
            Circle()
                .stroke(AppColors.accentSoft, lineWidth: 9)
                .frame(width: 104, height: 104)
                .opacity(viewModel.isRecording ? 0.32 : 0.18)
                .scaleEffect(viewModel.isRecording ? 1.12 : 1.0)
                .animation(.easeInOut(duration: 1).repeatForever(autoreverses: true), value: viewModel.isRecording)
            Image(systemName: viewModel.isRecording ? "stop.fill" : "mic.fill")
                .font(.system(size: 26, weight: .bold))
                .foregroundColor(AppColors.background)
        }
        .frame(width: 112, height: 112)
    }

    private var photoStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.md) {
                if viewModel.capturedPhotos.isEmpty {
                    Label("Recordings", systemImage: "rectangle.stack")
                        .font(Typography.caption)
                        .foregroundColor(AppColors.textSecondary)
                        .padding(.horizontal, Spacing.md)
                        .padding(.vertical, Spacing.sm)
                        .background(AppColors.cardSubtle, in: Capsule())
                }
                ForEach(viewModel.capturedPhotos) { photo in
                    Image(uiImage: photo.image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 72, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(AppColors.border, lineWidth: 1)
                        )
                        .shadow(color: AppColors.shadow, radius: 10, x: 0, y: 6)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.vertical, Spacing.md)
        }
    }

    private func toggleRecording() async {
        if viewModel.isRecording || viewModel.hasUnsavedRecording {
            if await viewModel.stopRecording() { dismiss() }
        } else {
            await viewModel.startRecording()
        }
    }

    private func capturePhoto() async {
#if targetEnvironment(simulator)
        await viewModel.addPhotoPlaceholder()
#else
        showCamera = true
#endif
    }
}

private struct AudioWaveform: View {
    let isRecording: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<44, id: \.self) { index in
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                AppColors.accent.opacity(index % 3 == 0 ? 0.9 : 0.52),
                                AppColors.textPrimary.opacity(0.18)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 3, height: height(for: index))
                    .opacity(isRecording ? 1 : 0.58)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: isRecording)
    }

    private func height(for index: Int) -> CGFloat {
        let wave = abs(sin(Double(index) * 0.47))
        let accent = index % 9 == 0 ? 16.0 : 0.0
        return CGFloat(14 + wave * 46 + accent)
    }
}
