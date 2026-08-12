import Foundation

// MARK: - Dose slots

/// When during the day a dose happens. Four coarse slots — caregivers think in
/// "morning meds" and "bedtime meds", not timestamps.
public enum DoseSlot: String, Codable, CaseIterable, Sendable, Identifiable {
    case morning
    case midday
    case evening
    case bedtime

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .morning: return "Morning"
        case .midday: return "Midday"
        case .evening: return "Evening"
        case .bedtime: return "Bedtime"
        }
    }

    public var systemImage: String {
        switch self {
        case .morning: return "sunrise.fill"
        case .midday: return "sun.max.fill"
        case .evening: return "sunset.fill"
        case .bedtime: return "moon.stars.fill"
        }
    }
}

// MARK: - Schedule

/// A medication's daily rhythm, derived from the free-text schedule the user
/// (or the label parser) wrote down. `slots` is in day order with no duplicates.
public struct DoseSchedule: Equatable, Sendable {
    public let slots: [DoseSlot]
    public let asNeeded: Bool

    public init(slots: [DoseSlot], asNeeded: Bool = false) {
        self.slots = slots
        self.asNeeded = asNeeded
    }

    /// True when the medication has concrete daily dose times worth tracking.
    public var isScheduled: Bool { !asNeeded && !slots.isEmpty }

    /// No recognizable daily cadence (blank, weekly, "as directed by lab results", …).
    public static let unscheduled = DoseSchedule(slots: [])
}

// MARK: - Parser

/// Turns free-text schedules ("twice daily with food", "every 8 hours",
/// "at bedtime", "PRN") into structured dose slots. Deliberately heuristic:
/// the schedule field stays free text — this only powers the daily checklist,
/// and an unparsed schedule degrades to a single morning check-in.
public enum MedicationScheduleParser {
    public static func parse(_ text: String) -> DoseSchedule {
        let lower = text.lowercased()
        guard !lower.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .unscheduled
        }

        if containsAny(lower, ["as needed", "when needed", "if needed", "when required", "as required"])
            || containsWord(lower, "prn") || containsWord(lower, "p\\.r\\.n\\.?") {
            return DoseSchedule(slots: [], asNeeded: true)
        }

        // Non-daily cadences: better to show nothing than a wrong daily reminder.
        if containsAny(lower, ["weekly", "once a week", "every week", "a week", "monthly", "once a month", "every other day", "every 2 days", "every two days"]) {
            return .unscheduled
        }

        var slots = Set<DoseSlot>()
        if containsAny(lower, ["morning", "breakfast", "when waking", "on waking", "upon waking"]) {
            slots.insert(.morning)
        }
        if containsAny(lower, ["noon", "midday", "lunch", "afternoon"]) {
            slots.insert(.midday)
        }
        if containsAny(lower, ["evening", "dinner", "supper"]) {
            slots.insert(.evening)
        }
        if containsAny(lower, ["bedtime", "before bed", "nightly", "nighttime"]) || containsWord(lower, "night") {
            slots.insert(.bedtime)
        }
        for slot in clockTimeSlots(in: lower) {
            slots.insert(slot)
        }

        let count = frequencyCount(in: lower)

        // "Twice daily with breakfast": one explicit slot but a count of two —
        // fill the remainder from the defaults for that count.
        if let count, count > slots.count {
            for slot in defaultSlots(for: count) where slots.count < count {
                slots.insert(slot)
            }
        }

        if slots.isEmpty {
            // Nothing recognized: assume once daily so the med still shows up
            // for a single check-in rather than disappearing.
            slots = Set(defaultSlots(for: count ?? 1))
        }

        return DoseSchedule(slots: DoseSlot.allCases.filter(slots.contains))
    }

    // MARK: Internals

    private static func defaultSlots(for count: Int) -> [DoseSlot] {
        switch max(1, min(count, 4)) {
        case 1: return [.morning]
        case 2: return [.morning, .evening]
        case 3: return [.morning, .midday, .evening]
        default: return [.morning, .midday, .evening, .bedtime]
        }
    }

    /// Doses per day, if the text states one ("twice daily", "every 8 hours", "TID").
    private static func frequencyCount(in text: String) -> Int? {
        if let hours = firstCapturedInt(in: text, pattern: "every\\s*([0-9]{1,2})\\s*(?:hours|hour|hrs|hr|h)\\b")
            ?? firstCapturedInt(in: text, pattern: "\\bq\\s*([0-9]{1,2})\\s*h\\b"),
           hours > 0 {
            return max(1, min(4, 24 / hours))
        }
        if containsAny(text, ["four times", "4 times", "4x"]) || containsWord(text, "qid") { return 4 }
        if containsAny(text, ["three times", "3 times", "3x", "thrice", "with meals", "with each meal", "every meal"]) || containsWord(text, "tid") { return 3 }
        if containsAny(text, ["twice", "two times", "2 times", "2x"]) || containsWord(text, "bid") { return 2 }
        if containsAny(text, ["once", "daily", "every day", "each day", "a day", "per day"]) || containsWord(text, "qd") { return 1 }
        return nil
    }

    /// Maps clock-time mentions ("8am", "7 p.m.") onto slots.
    private static func clockTimeSlots(in text: String) -> [DoseSlot] {
        guard let regex = try? NSRegularExpression(pattern: "([0-9]{1,2})(?::[0-9]{2})?\\s*([ap])\\.?m\\.?\\b") else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range).compactMap { match in
            guard let hourRange = Range(match.range(at: 1), in: text),
                  let meridiemRange = Range(match.range(at: 2), in: text),
                  let hour = Int(text[hourRange]) else { return nil }
            if text[meridiemRange] == "a" {
                return hour == 12 ? .bedtime : .morning  // 12 am is midnight
            }
            switch hour {
            case 12, 1...4: return .midday
            case 5...8: return .evening
            default: return .bedtime
            }
        }
    }

    private static func containsAny(_ text: String, _ needles: [String]) -> Bool {
        needles.contains { text.contains($0) }
    }

    private static func containsWord(_ text: String, _ word: String) -> Bool {
        text.range(of: "\\b\(word)\\b", options: .regularExpression) != nil
    }

    private static func firstCapturedInt(in text: String, pattern: String) -> Int? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let captureRange = Range(match.range(at: 1), in: text) else { return nil }
        return Int(text[captureRange])
    }
}

// MARK: - Daily checklist

/// The Today screen's med checklist: active medications fanned out into slot
/// groups, with per-dose taken state. Pure data in/out so it tests on Linux.
public struct DoseChecklist: Equatable {
    public struct MedicationInput: Equatable {
        public let id: String
        public let name: String
        public let dosage: String
        public let schedule: String
        public let takenSlots: Set<DoseSlot>

        public init(id: String, name: String, dosage: String = "", schedule: String = "", takenSlots: Set<DoseSlot> = []) {
            self.id = id
            self.name = name
            self.dosage = dosage
            self.schedule = schedule
            self.takenSlots = takenSlots
        }
    }

    public struct Item: Equatable, Identifiable, Sendable {
        public let medicationID: String
        public let name: String
        public let dosage: String
        public let slot: DoseSlot
        public let isTaken: Bool

        public var id: String { "\(medicationID)|\(slot.rawValue)" }
    }

    public struct Group: Equatable, Identifiable {
        public let slot: DoseSlot
        public let items: [Item]

        public var id: String { slot.rawValue }
        public var takenCount: Int { items.filter(\.isTaken).count }
        public var isComplete: Bool { takenCount == items.count }
    }

    /// Only slots that have doses, in day order (morning → bedtime).
    public let groups: [Group]
    /// Names of as-needed (PRN) medications, listed for reference, not tracked.
    public let asNeededNames: [String]

    public var totalCount: Int { groups.reduce(0) { $0 + $1.items.count } }
    public var takenCount: Int { groups.reduce(0) { $0 + $1.takenCount } }
    public var isEmpty: Bool { groups.isEmpty && asNeededNames.isEmpty }

    public static func build(medications: [MedicationInput]) -> DoseChecklist {
        var itemsBySlot: [DoseSlot: [Item]] = [:]
        var asNeeded: [String] = []

        for med in medications {
            let schedule = MedicationScheduleParser.parse(med.schedule)
            if schedule.asNeeded {
                asNeeded.append(med.name)
                continue
            }
            for slot in schedule.slots {
                itemsBySlot[slot, default: []].append(Item(
                    medicationID: med.id,
                    name: med.name,
                    dosage: med.dosage,
                    slot: slot,
                    isTaken: med.takenSlots.contains(slot)
                ))
            }
        }

        let groups = DoseSlot.allCases.compactMap { slot -> Group? in
            guard let items = itemsBySlot[slot], !items.isEmpty else { return nil }
            return Group(slot: slot, items: items.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending })
        }

        return DoseChecklist(groups: groups, asNeededNames: asNeeded.sorted())
    }
}
