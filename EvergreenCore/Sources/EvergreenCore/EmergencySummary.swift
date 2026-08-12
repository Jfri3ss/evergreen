import Foundation

/// A plain snapshot of the emergency profile, decoupled from persistence.
/// The app maps its models into this; the formatter renders shareable text,
/// and the widget reads a Codable copy from the shared app group.
public struct EmergencySnapshot: Codable, Equatable {
    public var name: String
    public var identityLine: String       // "DOB: Mar 3, 1948 · Age 78 · Blood type O+"
    public var allergies: [String]        // "Penicillin (Severe) — Anaphylaxis"
    public var conditions: [String]
    public var medications: [String]
    public var insurance: [String]
    public var contacts: [String]
    public var notes: String

    public init(name: String, identityLine: String = "", allergies: [String] = [],
                conditions: [String] = [], medications: [String] = [],
                insurance: [String] = [], contacts: [String] = [], notes: String = "") {
        self.name = name
        self.identityLine = identityLine
        self.allergies = allergies
        self.conditions = conditions
        self.medications = medications
        self.insurance = insurance
        self.contacts = contacts
        self.notes = notes
    }
}

public enum EmergencySummaryFormatter {
    public static func plainText(from snapshot: EmergencySnapshot) -> String {
        var sections: [String] = []
        sections.append("EMERGENCY PROFILE — \(snapshot.name)")
        if !snapshot.identityLine.isEmpty {
            sections.append(snapshot.identityLine)
        }

        // Allergies always appear — "none recorded" is itself critical ER information.
        if snapshot.allergies.isEmpty {
            sections.append("ALLERGIES\nNo known allergies recorded.")
        } else {
            sections.append(section("ALLERGIES", snapshot.allergies))
        }

        if !snapshot.conditions.isEmpty {
            sections.append(section("CONDITIONS", snapshot.conditions))
        }
        if !snapshot.medications.isEmpty {
            sections.append(section("CURRENT MEDICATIONS", snapshot.medications))
        }
        if !snapshot.insurance.isEmpty {
            sections.append(section("INSURANCE", snapshot.insurance))
        }
        if !snapshot.contacts.isEmpty {
            sections.append(section("CARE TEAM & CONTACTS", snapshot.contacts))
        }
        if !snapshot.notes.isEmpty {
            sections.append(section("NOTES", [snapshot.notes]))
        }

        return sections.joined(separator: "\n\n")
    }

    private static func section(_ title: String, _ items: [String]) -> String {
        title + "\n" + items.map { "• \($0)" }.joined(separator: "\n")
    }
}
