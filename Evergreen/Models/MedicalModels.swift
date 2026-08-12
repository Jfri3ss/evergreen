import Foundation
import SwiftData

@Model
final class Medication {
    var name: String = ""
    var dosage: String = ""       // "50 mg"
    var schedule: String = ""     // "Twice daily with food"
    var purpose: String = ""      // "Blood pressure"
    var prescribedBy: String = ""
    var pharmacy: String = ""
    var refillDueDate: Date?
    var isActive: Bool = true
    var notes: String = ""
    var createdAt: Date = Date.now
    var recipient: CareRecipient?

    init(name: String = "", dosage: String = "", schedule: String = "") {
        self.name = name
        self.dosage = dosage
        self.schedule = schedule
    }
}

enum AllergySeverity: String, Codable, CaseIterable, Identifiable {
    case mild = "Mild"
    case moderate = "Moderate"
    case severe = "Severe"
    var id: String { rawValue }
}

@Model
final class Allergy {
    var name: String = ""                 // "Penicillin"
    var severityRaw: String = AllergySeverity.moderate.rawValue
    var reaction: String = ""             // "Anaphylaxis"
    var recipient: CareRecipient?

    init(name: String = "", severity: AllergySeverity = .moderate, reaction: String = "") {
        self.name = name
        self.severityRaw = severity.rawValue
        self.reaction = reaction
    }

    var severity: AllergySeverity {
        get { AllergySeverity(rawValue: severityRaw) ?? .moderate }
        set { severityRaw = newValue.rawValue }
    }
}

@Model
final class Condition {
    var name: String = ""                 // "Type 2 diabetes"
    var diagnosedYear: Int?
    var notes: String = ""
    var recipient: CareRecipient?

    init(name: String = "") {
        self.name = name
    }
}
