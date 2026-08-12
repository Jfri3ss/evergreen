import Foundation
import SwiftData

/// The parent (or other loved one) this family cares for. v1 supports one recipient;
/// the model allows more later. All properties have defaults and relationships are
/// optional to stay CloudKit-compatible (see ARCHITECTURE.md).
@Model
final class CareRecipient {
    var name: String = ""
    var relationshipLabel: String = "" // "Mom", "Dad", "Aunt June"
    var birthDate: Date?
    var bloodType: String = ""
    var primaryLanguage: String = ""
    var livingSituation: String = "" // "Lives alone", "Assisted living — Sunrise Villa"
    var notes: String = ""
    @Attribute(.externalStorage) var photoData: Data?
    var createdAt: Date = Date.now

    @Relationship(deleteRule: .cascade, inverse: \Medication.recipient)
    var medications: [Medication]? = []

    @Relationship(deleteRule: .cascade, inverse: \Allergy.recipient)
    var allergies: [Allergy]? = []

    @Relationship(deleteRule: .cascade, inverse: \Condition.recipient)
    var conditions: [Condition]? = []

    @Relationship(deleteRule: .cascade, inverse: \CareContact.recipient)
    var contacts: [CareContact]? = []

    @Relationship(deleteRule: .cascade, inverse: \InsurancePolicy.recipient)
    var insurancePolicies: [InsurancePolicy]? = []

    @Relationship(deleteRule: .cascade, inverse: \VaultDocument.recipient)
    var documents: [VaultDocument]? = []

    @Relationship(deleteRule: .cascade, inverse: \TimelineEntry.recipient)
    var timeline: [TimelineEntry]? = []

    @Relationship(deleteRule: .cascade, inverse: \CareTask.recipient)
    var tasks: [CareTask]? = []

    init(name: String = "", relationshipLabel: String = "") {
        self.name = name
        self.relationshipLabel = relationshipLabel
    }

    var displayName: String {
        relationshipLabel.isEmpty ? name : relationshipLabel
    }

    var age: Int? {
        guard let birthDate else { return nil }
        return Calendar.current.dateComponents([.year], from: birthDate, to: .now).year
    }
}
