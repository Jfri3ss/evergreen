import Foundation

struct VaultAnswer {
    let documentTitle: String
    let snippet: String
}

/// Answering interface for the vault. v1 ships keyword retrieval; v1.1 slots an
/// on-device LLM (Foundation Models) or server model behind the same protocol.
protocol VaultIntelligence {
    func answer(question: String, in documents: [VaultDocument]) -> VaultAnswer?
}

/// Naive-but-honest v1: score each OCR line by keyword overlap with the question,
/// return the best-scoring line with a little context around it.
struct KeywordVaultIntelligence: VaultIntelligence {
    private static let stopWords: Set<String> = [
        "the", "a", "an", "is", "are", "was", "what", "whats", "who", "where",
        "when", "how", "for", "of", "on", "in", "to", "and", "or", "my", "mom",
        "moms", "dad", "dads", "her", "his", "their", "number", "does", "do",
    ]

    func answer(question: String, in documents: [VaultDocument]) -> VaultAnswer? {
        let keywords = question
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 2 && !Self.stopWords.contains($0) }
        guard !keywords.isEmpty else { return nil }

        var best: (score: Int, title: String, snippet: String)?

        for document in documents {
            let titleWords = Set(document.title.lowercased()
                .components(separatedBy: CharacterSet.alphanumerics.inverted))
            let titleScore = keywords.filter { titleWords.contains($0) }.count * 2

            let lines = document.ocrText.components(separatedBy: .newlines)
            for (index, line) in lines.enumerated() {
                let lineWords = Set(line.lowercased()
                    .components(separatedBy: CharacterSet.alphanumerics.inverted))
                let lineScore = keywords.filter { lineWords.contains($0) }.count
                let score = lineScore + titleScore
                guard score > 0, lineScore > 0 || titleScore > 0 else { continue }

                if score > (best?.score ?? 0) {
                    let context = lines[max(0, index - 1)...min(lines.count - 1, index + 1)]
                    best = (score, document.title, context.joined(separator: "\n"))
                }
            }

            // Title-only match (e.g. asking for a card that was scanned but OCR'd poorly).
            if titleScore > (best?.score ?? 0), !document.ocrText.isEmpty {
                best = (titleScore, document.title, String(document.ocrText.prefix(240)))
            }
        }

        guard let best else { return nil }
        return VaultAnswer(documentTitle: best.title, snippet: best.snippet)
    }
}
