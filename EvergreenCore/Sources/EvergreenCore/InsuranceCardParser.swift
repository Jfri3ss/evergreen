import Foundation

public struct ParsedInsurance: Equatable {
    public var carrier: String
    public var planName: String
    public var memberID: String
    public var groupNumber: String

    public init(carrier: String = "", planName: String = "",
                memberID: String = "", groupNumber: String = "") {
        self.carrier = carrier
        self.planName = planName
        self.memberID = memberID
        self.groupNumber = groupNumber
    }
}

/// Turns the OCR text of an insurance card into a structured policy draft.
/// Same philosophy as the medication parser: prefill, human confirms.
public enum InsuranceCardParser {
    private static let memberIDPattern = try! NSRegularExpression(
        pattern: #"(?:member\s*id|medicare\s*number|member\s*#|id\s*#|id\s*number)\s*[:#]?\s*([A-Za-z0-9][A-Za-z0-9\-]{4,})"#,
        options: [.caseInsensitive]
    )

    private static let groupPattern = try! NSRegularExpression(
        pattern: #"(?:group|grp)\s*(?:no|number|#)?\s*[:#]?\s*([A-Za-z0-9][A-Za-z0-9\-]{1,})"#,
        options: [.caseInsensitive]
    )

    private static let carriers: [(needle: String, canonical: String)] = [
        ("MEDICARE", "Medicare"),
        ("MEDICAID", "Medicaid"),
        ("BLUE CROSS", "Blue Cross"),
        ("BLUE SHIELD", "Blue Shield"),
        ("UNITEDHEALTH", "UnitedHealthcare"),
        ("UNITED HEALTHCARE", "UnitedHealthcare"),
        ("AETNA", "Aetna"),
        ("CIGNA", "Cigna"),
        ("HUMANA", "Humana"),
        ("ANTHEM", "Anthem"),
        ("KAISER", "Kaiser Permanente"),
    ]

    private static let planTokens: [(needle: String, canonical: String)] = [
        ("PART A", "Part A"), ("PART B", "Part B"),
        ("PART C", "Part C"), ("PART D", "Part D"),
        ("PLAN G", "Plan G"), ("PLAN N", "Plan N"),
        ("MEDICARE ADVANTAGE", "Medicare Advantage"),
        ("PPO", "PPO"), ("HMO", "HMO"), ("EPO", "EPO"),
    ]

    public static func parse(_ text: String) -> ParsedInsurance? {
        let upper = text.uppercased()
        var result = ParsedInsurance()

        if let carrier = carriers.first(where: { upper.contains($0.needle) }) {
            result.carrier = carrier.canonical
        }

        var plans: [String] = []
        for token in planTokens where upper.contains(token.needle) {
            if !plans.contains(token.canonical) {
                plans.append(token.canonical)
            }
        }
        result.planName = plans.joined(separator: ", ")

        if let match = memberIDPattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: 1), in: text) {
            let candidate = String(text[range])
            if candidate.contains(where: \.isNumber) {
                result.memberID = candidate.uppercased()
            }
        }

        if let match = groupPattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: 1), in: text) {
            result.groupNumber = String(text[range]).uppercased()
        }

        guard !result.carrier.isEmpty || !result.memberID.isEmpty else { return nil }
        return result
    }
}
