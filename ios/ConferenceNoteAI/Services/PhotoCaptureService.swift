#if canImport(PhotosUI)
import Foundation
import SwiftUI
import PhotosUI
import UIKit
import Vision
import ImageIO

struct CapturedPhoto: Identifiable {
    let id = UUID()
    let image: UIImage
    let timestamp: Date
    let ocrText: String?

    init(image: UIImage, timestamp: Date, ocrText: String? = nil) {
        self.image = image
        self.timestamp = timestamp
        self.ocrText = ocrText
    }

    var fileURL: URL? {
        do {
            let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            let dir = base.appendingPathComponent("ConferenceNoteAI/Photos", isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
            let url = dir.appendingPathComponent("photo_\(id).jpg")
            if FileManager.default.fileExists(atPath: url.path) { return url }
            guard let data = image.jpegData(compressionQuality: 0.85) else { return nil }
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            return url
        } catch {
            return nil
        }
    }
}

final class PhotoCaptureService: ObservableObject {
    @Published var captured: [CapturedPhoto] = []

    func loadImage(from item: PhotosPickerItem) async {
        if let data = try? await item.loadTransferable(type: Data.self), let uiImage = UIImage(data: data) {
            let ocrText = await recognizeText(in: uiImage)
            await MainActor.run {
                let photo = CapturedPhoto(image: uiImage, timestamp: Date(), ocrText: ocrText)
                self.captured.insert(photo, at: 0)
            }
        }
    }

    func recognizeText(in image: UIImage) async -> String? {
        guard let cgImage = image.cgImage else { return nil }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)

        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.usesLanguageCorrection = true

                let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
                do {
                    try handler.perform([request])
                    let lines = request.results?
                        .compactMap { $0.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines) }
                        .filter { !$0.isEmpty } ?? []
                    let text = lines.joined(separator: "\n")
                    continuation.resume(returning: text.isEmpty ? nil : text)
                } catch {
                    continuation.resume(returning: nil)
                }
            }
        }
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up:
            self = .up
        case .upMirrored:
            self = .upMirrored
        case .down:
            self = .down
        case .downMirrored:
            self = .downMirrored
        case .left:
            self = .left
        case .leftMirrored:
            self = .leftMirrored
        case .right:
            self = .right
        case .rightMirrored:
            self = .rightMirrored
        @unknown default:
            self = .up
        }
    }
}
#else
import Foundation
import SwiftUI
import UIKit

struct CapturedPhoto: Identifiable {
    let id = UUID()
    let image = UIImage()
    let timestamp = Date()
    let ocrText: String? = nil
    var fileURL: URL? { nil }
}

final class PhotoCaptureService: ObservableObject {
    @Published var captured: [CapturedPhoto] = []
    func loadImage(from _: Any) async {
        // PhotosPicker not available on this platform/toolchain.
    }
    func recognizeText(in _: UIImage) async -> String? { nil }
}
#endif
