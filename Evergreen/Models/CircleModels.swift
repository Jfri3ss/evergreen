import Foundation
import SwiftData

enum TimelineKind: String, Codable, CaseIterable, Identifiable {
    case update = "Update"
    case appointment = "Appointment"
    case medicationChange = "Medication Change"
    case visitSummary = "Visit Summary"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .update: "text.bubble"
        case .appointment: "calendar"
        case .medicationChange: "pills"
        case .visitSummary: "waveform"
        }
    }

    /// Kinds a user can compose by hand (visit summaries come from the scribe).
    static var composable: [TimelineKind] {
        [.update, .appointment, .medicationChange]
    }
}

/// One entry in the shared family timeline — the replacement for the sibling group text.
@Model
final class TimelineEntry {
    var kindRaw: String = TimelineKind.update.rawValue
    var title: String = ""
    var body: String = ""
    var date: Date = Date.now       // for appointments: when it happens
    var location: String = ""       // appointments only
    var authorName: String = ""
    var createdAt: Date = Date.now
    var recipient: CareRecipient?

    init(kind: TimelineKind = .update, title: String = "", body: String = "", date: Date = .now) {
        self.kindRaw = kind.rawValue
        self.title = title
        self.body = body
        self.date = date
    }

    var kind: TimelineKind {
        get { TimelineKind(rawValue: kindRaw) ?? .update }
        set { kindRaw = newValue.rawValue }
    }
}

@Model
final class CareTask {
    var title: String = ""
    var details: String = ""
    var dueDate: Date?
    var assigneeName: String = ""   // becomes a CircleMember reference in v1.5
    var isDone: Bool = false
    var createdAt: Date = Date.now
    var recipient: CareRecipient?

    init(title: String = "", dueDate: Date? = nil, assigneeName: String = "") {
        self.title = title
        self.dueDate = dueDate
        self.assigneeName = assigneeName
    }
}

enum CircleRole: String, Codable, CaseIterable, Identifiable {
    case organizer = "Organizer"
    case family = "Family"
    case helper = "Helper"
    var id: String { rawValue }
}

/// v1: a roster the organizer maintains. v1.5: CKShare participants with real accounts.
@Model
final class CircleMember {
    var name: String = ""
    var roleRaw: String = CircleRole.family.rawValue
    var phone: String = ""
    var email: String = ""
    var createdAt: Date = Date.now

    init(name: String = "", role: CircleRole = .family) {
        self.name = name
        self.roleRaw = role.rawValue
    }

    var role: CircleRole {
        get { CircleRole(rawValue: roleRaw) ?? .family }
        set { roleRaw = newValue.rawValue }
    }
}
