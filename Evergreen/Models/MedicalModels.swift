import Foundation
import SwiftData
import EvergreenCore

@Model
final class Medication {
    var uuid: UUID = UUID()       // stable key for dose-checklist items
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

    @Relationship(deleteRule: .cascade, inverse: \DoseLogEntry.medication)
    var doseLog: [DoseLogEntry]? = []

    init(name: String = "", dosage: String = "", schedule: String = "") {
        self.name = name
        self.dosage = dosage
        self.schedule = schedule
    }

    /// Slots taken today, for the Today checklist.
    func takenSlots(on date: Date = .now, calendar: Calendar = .current) -> Set<DoseSlot> {
        Set((doseLog ?? [])
            .filter { calendar.isDate($0.day, inSameDayAs: date) }
            .map(\.slot))
    }
}

/// One "mark taken" tap: this medication, this slot, this day. Deleting the
/// entry un-marks the dose.
@Model
final class DoseLogEntry {
    var slotRaw: String = DoseSlot.morning.rawValue
    var day: Date = Calendar.current.startOfDay(for: .now)
    var takenAt: Date = Date.now
    var medication: Medication?

    init(slot: DoseSlot = .morning, day: Date = Calendar.current.startOfDay(for: .now)) {
        self.slotRaw = slot.rawValue
        self.day = day
        self.takenAt = .now
    }

    var slot: DoseSlot {
        get { DoseSlot(rawValue: slotRaw) ?? .morning }
        set { slotRaw = newValue.rawValue }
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
