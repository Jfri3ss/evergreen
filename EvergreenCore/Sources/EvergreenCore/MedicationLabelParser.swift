import Foundation

public struct ParsedMedication: Equatable {
    public var name: String
    public var dosage: String
    public var schedule: String
    public var prescriber: String
    public var pharmacy: String

    public init(name: String, dosage: String = "", schedule: String = "",
                prescriber: String = "", pharmacy: String = "") {
        self.name = name
        self.dosage = dosage
        self.schedule = schedule
        self.prescriber = prescriber
        self.pharmacy = pharmacy
    }
}

/// Turns the OCR text of a prescription label into a structured medication draft.
/// Heuristic by design: it prefills an editor for a human to confirm, so precision
/// beats recall and every field is optional except the name.
public enum MedicationLabelParser {
    private static let drugPattern = try! NSRegularExpression(
        pattern: #"^([A-Za-z][A-Za-z\- ]+?)\s+(\d+(?:\.\d+)?)\s*(mg|mcg|g|ml|unit|units|%)\b"#,
        options: [.caseInsensitive]
    )

    private static let pharmacyChains = [
        "CVS", "WALGREENS", "RITE AID", "WALMART", "KROGER",
        "COSTCO", "SAFEWAY", "PUBLIX", "H-E-B",
    ]

    public static func parse(_ text: String) -> ParsedMedication? {
        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var name = ""
        var dosage = ""
        var schedule = ""
        var prescriber = ""
        var pharmacy = ""

        for line in lines {
            let upper = line.uppercased()

            if name.isEmpty,
               let match = drugPattern.firstMatch(
                   in: line, range: NSRange(line.startIndex..., in: line)
               ),
               let nameRange = Range(match.range(at: 1), in: line),
               let amountRange = Range(match.range(at: 2), in: line),
               let unitRange = Range(match.range(at: 3), in: line) {
                name = String(line[nameRange])
                    .trimmingCharacters(in: .whitespaces)
                    .capitalized
                dosage = "\(line[amountRange]) \(line[unitRange].lowercased())"
                continue
            }

            if schedule.isEmpty, upper.hasPrefix("TAKE ") {
                schedule = sentenceCase(line)
                continue
            }

            if prescriber.isEmpty, upper.hasPrefix("DR.") || upper.hasPrefix("DR ") {
                let rest = line.dropFirst(upper.hasPrefix("DR.") ? 3 : 3)
                    .trimmingCharacters(in: .whitespaces)
                if !rest.isEmpty {
                    prescriber = "Dr. \(rest.capitalized)"
                }
                continue
            }

            if pharmacy.isEmpty {
                if let chain = pharmacyChains.first(where: { upper.contains($0) }) {
                    pharmacy = chain.capitalized + (upper.contains("PHARMACY") ? " Pharmacy" : "")
                } else if upper.contains("PHARMACY") {
                    pharmacy = line.capitalized
                }
            }
        }

        guard !name.isEmpty else { return nil }
        return ParsedMedication(
            name: name, dosage: dosage, schedule: schedule,
            prescriber: prescriber, pharmacy: pharmacy
        )
    }

    private static func sentenceCase(_ line: String) -> String {
        let lowered = line.lowercased()
        guard let first = lowered.first else { return lowered }
        return first.uppercased() + lowered.dropFirst()
    }
}
