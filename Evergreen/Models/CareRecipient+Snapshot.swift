import Foundation
import EvergreenCore

extension CareRecipient {
    /// Maps the live profile into the platform-independent snapshot that the
    /// text formatter (and eventually widgets / watch) render from.
    func emergencySnapshot() -> EmergencySnapshot {
        var identity: [String] = []
        if let birthDate {
            identity.append("DOB: \(birthDate.formatted(date: .abbreviated, time: .omitted))")
        }
        if let age {
            identity.append("Age \(age)")
        }
        if !bloodType.isEmpty {
            identity.append("Blood type \(bloodType)")
        }

        return EmergencySnapshot(
            name: name,
            identityLine: identity.joined(separator: " · "),
            allergies: (allergies ?? []).map { allergy in
                var line = "\(allergy.name) (\(allergy.severity.rawValue))"
                if !allergy.reaction.isEmpty { line += " — \(allergy.reaction)" }
                return line
            },
            conditions: (conditions ?? []).map { condition in
                var line = condition.name
                if let year = condition.diagnosedYear { line += " (since \(year))" }
                return line
            },
            medications: (medications ?? []).filter(\.isActive).map { med in
                var line = "\(med.name) \(med.dosage)"
                if !med.schedule.isEmpty { line += " — \(med.schedule)" }
                return line
            },
            insurance: (insurancePolicies ?? []).map { policy in
                var line = "\(policy.carrier) \(policy.planName)"
                if !policy.memberID.isEmpty { line += " — Member ID \(policy.memberID)" }
                if !policy.groupNumber.isEmpty { line += ", Group \(policy.groupNumber)" }
                return line
            },
            contacts: (contacts ?? []).map { contact in
                var line = "\(contact.name) — \(contact.role.rawValue)"
                if !contact.specialty.isEmpty { line += " (\(contact.specialty))" }
                if !contact.phone.isEmpty { line += " — \(contact.phone)" }
                return line
            },
            notes: notes
        )
    }
}
