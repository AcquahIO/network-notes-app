import Foundation
import Combine
#if canImport(PhotosUI)
import PhotosUI
#endif
#if canImport(UIKit)
import UIKit
#endif

@MainActor
final class RecordingViewModel: ObservableObject {
    @Published var sessionTitle: String = ""
    @Published var isRecording: Bool = false
    @Published var isProcessing: Bool = false
    @Published var elapsed: TimeInterval = 0
    @Published var capturedPhotos: [CapturedPhoto] = []
    @Published var errorMessage: String?
    @Published var showMicrophoneSettings: Bool = false

    private let recorder = RecordingService()
    private let photoService = PhotoCaptureService()
    private var cancellables = Set<AnyCancellable>()

    init() {
        recorder.$elapsed
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.elapsed = $0 }
            .store(in: &cancellables)

        recorder.$isRecording
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.isRecording = $0 }
            .store(in: &cancellables)

        photoService.$captured
            .receive(on: DispatchQueue.main)
            .sink { [weak self] photos in self?.capturedPhotos = photos }
            .store(in: &cancellables)
    }

    private var pendingSave: SessionDetail?
    private var photos: [PhotoAsset] = []
    private var started: Date?
    @Published private(set) var hasUnsavedRecording = false

    func startRecording() async {
        guard !isProcessing, !hasUnsavedRecording, !recorder.isRecording else { return }
        isProcessing = true
        defer { isProcessing = false }
        showMicrophoneSettings = false
        do {
            try await recorder.requestMicrophonePermission()
            _ = try recorder.startRecording()
            started = Date()
        } catch {
            showMicrophoneSettings = error is RecordingService.RecordingError
            errorMessage = error.localizedDescription
        }
    }

    func stopRecording() async -> Bool {
        guard !isProcessing else { return false }
        isProcessing = true
        defer { isProcessing = false }
        if pendingSave == nil {
            guard let result = recorder.stopRecording() else {
                errorMessage = "Could not finish the recording."
                return false
            }
            let title = sessionTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            let session = Session(id: UUID().uuidString,
                                  title: title.isEmpty ? "Recording " + Date().formatted() : title,
                                  status: .saved, startedAt: started, endedAt: Date(),
                                  durationSeconds: result.duration, photoCount: photos.count)
            let audio = AudioRecording(id: UUID().uuidString, fileUrl: result.url.lastPathComponent,
                                       durationSeconds: result.duration)
            pendingSave = SessionDetail(session: session, audio: audio, photos: photos,
                                        transcript: [], summary: nil, resources: [], chatMessages: [])
            hasUnsavedRecording = true
        }
        guard let pendingSave else { return false }
        do {
            try await LocalStore.shared.save(pendingSave)
            hasUnsavedRecording = false
            return true
        } catch {
            errorMessage = "Could not save the session. Check available storage and retry."
            return false
        }
    }

    func addCapturedPhoto(image: UIImage) async {
        guard recorder.isRecording, !isProcessing else { return }
        isProcessing = true
        defer { isProcessing = false }
        let seconds = Int(recorder.elapsed)
        let photo = CapturedPhoto(image: image, timestamp: Date(), ocrText: await photoService.recognizeText(in: image))
        guard let url = photo.fileURL else {
            errorMessage = "Could not save this photo. Check available storage."
            return
        }
        photos.append(PhotoAsset(id: photo.id.uuidString, fileUrl: url.lastPathComponent,
                                 takenAtOffsetSeconds: seconds, ocrText: photo.ocrText))
        photoService.captured.insert(photo, at: 0)
    }

    func addPhotoPlaceholder() async {
#if targetEnvironment(simulator)
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 320, height: 180))
        let image = renderer.image { context in
            UIColor(red: 0.95, green: 0.90, blue: 0.84, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 320, height: 180))

            let titleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 30),
                .foregroundColor: UIColor(red: 0.27, green: 0.16, blue: 0.16, alpha: 1)
            ]
            let bodyAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 20, weight: .semibold),
                .foregroundColor: UIColor(red: 0.27, green: 0.16, blue: 0.16, alpha: 1)
            ]
            "AI NOTES".draw(at: CGPoint(x: 24, y: 24), withAttributes: titleAttributes)
            "FOLLOW UP".draw(at: CGPoint(x: 28, y: 78), withAttributes: bodyAttributes)
            "RESOURCES".draw(at: CGPoint(x: 28, y: 112), withAttributes: bodyAttributes)
            "DECISIONS".draw(at: CGPoint(x: 28, y: 146), withAttributes: bodyAttributes)
        }

        await addCapturedPhoto(image: image)
#else
        // On device, leave as a noop here. The real camera flow should be triggered elsewhere.
        return
#endif
    }

    var elapsedString: String {
        let total = Int(elapsed)
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
