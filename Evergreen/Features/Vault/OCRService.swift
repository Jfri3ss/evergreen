import UIKit
import Vision

/// On-device text recognition. Private by architecture: nothing leaves the phone.
enum OCRService {
    static func recognizeText(in images: [UIImage]) async -> String {
        var pageTexts: [String] = []
        for image in images {
            guard let cgImage = image.cgImage else { continue }
            let text = await recognizeText(in: cgImage)
            if !text.isEmpty {
                pageTexts.append(text)
            }
        }
        return pageTexts.joined(separator: "\n\n")
    }

    private static func recognizeText(in cgImage: CGImage) async -> String {
        await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                let lines = observations.compactMap { $0.topCandidates(1).first?.string }
                continuation.resume(returning: lines.joined(separator: "\n"))
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage)
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: "")
                }
            }
        }
    }
}
