import UIKit
import Vision

/// On-device text recognition. Private by architecture: nothing leaves the phone.
enum OCRService {
    static func recognizeText(in images: [UIImage]) async -> String {
        let cgImages = images.compactMap(\.cgImage)
        guard !cgImages.isEmpty else { return "" }

        // VNImageRequestHandler.perform is synchronous, so run the whole batch
        // off the main actor and read results directly — no continuations to misfire.
        let task = Task.detached(priority: .userInitiated) { () -> String in
            var pageTexts: [String] = []
            for cgImage in cgImages {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.usesLanguageCorrection = true

                let handler = VNImageRequestHandler(cgImage: cgImage)
                guard (try? handler.perform([request])) != nil else { continue }

                let lines = (request.results ?? [])
                    .compactMap { $0.topCandidates(1).first?.string }
                if !lines.isEmpty {
                    pageTexts.append(lines.joined(separator: "\n"))
                }
            }
            return pageTexts.joined(separator: "\n\n")
        }
        return await task.value
    }
}
