import Foundation

/// Structured summary of a recorded doctor visit.
public struct VisitSummary: Equatable {
    public var keyPoints: [String]
    public var actionItems: [String]
    public var medicationChanges: [String]

    public init(keyPoints: [String] = [], actionItems: [String] = [], medicationChanges: [String] = []) {
        self.keyPoints = keyPoints
        self.actionItems = actionItems
        self.medicationChanges = medicationChanges
    }

    public var isEmpty: Bool {
        keyPoints.isEmpty && actionItems.isEmpty && medicationChanges.isEmpty
    }

    /// Renders the summary as shareable/postable text.
    public var formattedText: String {
        var sections: [String] = []
        if !medicationChanges.isEmpty {
            sections.append("MEDICATION CHANGES\n" + medicationChanges.map { "• \($0)" }.joined(separator: "\n"))
        }
        if !actionItems.isEmpty {
            sections.append("TO DO\n" + actionItems.map { "• \($0)" }.joined(separator: "\n"))
        }
        if !keyPoints.isEmpty {
            sections.append("KEY POINTS\n" + keyPoints.map { "• \($0)" }.joined(separator: "\n"))
        }
        return sections.joined(separator: "\n\n")
    }
}

/// Heuristic transcript summarizer. Same philosophy as the label parsers: it drafts,
/// a human confirms. v1.1 upgrade path: an on-device LLM behind this same signature,
/// with these heuristics as the offline fallback.
public enum VisitTranscriptParser {
    private static let medChangeVerbs = [
        "start", "starting", "stop", "stopping", "increase", "increasing",
        "decrease", "decreasing", "lower", "raise", "switch", "switching",
        "adjust", "double", "halve", "taper",
    ]

    private static let medContextWords = [
        "dose", "dosage", "mg", "mcg", "milligram", "microgram",
        "medication", "medicine", "prescription", "pill", "tablet", "taking",
    ]

    private static let actionPhrases = [
        "schedule", "follow up", "follow-up", "make an appointment", "come back",
        "call ", "pick up", "refill", "book", "check in", "blood work",
        "blood test", "lab work", "x-ray", "mri", "ct scan", "bring",
    ]

    private static let keyPointMarkers = [
        "diagnos", "blood pressure", "cholesterol", "a1c", "glucose",
        "results", "test came back", "levels", "improved", "improving",
        "worse", "worsening", "stable", "normal range",
    ]

    public static func summarize(_ transcript: String) -> VisitSummary {
        var summary = VisitSummary()

        for sentence in sentences(in: transcript) {
            let lower = sentence.lowercased()

            let isMedChange = medChangeVerbs.contains { lower.contains($0) }
                && medContextWords.contains { lower.contains($0) }
            if isMedChange {
                summary.medicationChanges.append(sentence)
                continue
            }

            if actionPhrases.contains(where: { lower.contains($0) }) {
                summary.actionItems.append(sentence)
                continue
            }

            if keyPointMarkers.contains(where: { lower.contains($0) }), summary.keyPoints.count < 5 {
                summary.keyPoints.append(sentence)
            }
        }

        return summary
    }

    private static func sentences(in text: String) -> [String] {
        text
            .components(separatedBy: CharacterSet(charactersIn: ".!?\n"))
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.count > 12 } // drop fragments and filler
    }
}
