import Foundation

// MARK: - Settings

/// When each dose slot's reminder fires, in minutes after midnight.
/// Users adjust these in Settings; these are the opinionated defaults.
public struct ReminderSettings: Equatable, Sendable {
    public var slotMinutes: [DoseSlot: Int]

    public static let defaultSlotMinutes: [DoseSlot: Int] = [
        .morning: 8 * 60,        // 8:00
        .midday: 12 * 60 + 30,   // 12:30
        .evening: 18 * 60,       // 18:00
        .bedtime: 21 * 60 + 30,  // 21:30
    ]

    public static let `default` = ReminderSettings()

    public init(slotMinutes: [DoseSlot: Int] = Self.defaultSlotMinutes) {
        self.slotMinutes = slotMinutes
    }

    public func minutes(for slot: DoseSlot) -> Int {
        slotMinutes[slot] ?? Self.defaultSlotMinutes[slot] ?? 8 * 60
    }
}

// MARK: - Planned notification

/// One local notification the app should have pending. Pure data — the app
/// maps triggers onto UNCalendarNotificationTrigger; this layer stays testable.
public struct PlannedNotification: Equatable, Identifiable, Sendable {
    public enum Trigger: Equatable, Sendable {
        /// Repeats every day at this wall-clock time.
        case dailyAt(hour: Int, minute: Int)
        /// Fires once at this specific local date and time.
        case onDate(DateComponents)
    }

    public let id: String
    public let title: String
    public let body: String
    public let trigger: Trigger

    public init(id: String, title: String, body: String, trigger: Trigger) {
        self.id = id
        self.title = title
        self.body = body
        self.trigger = trigger
    }
}

// MARK: - Planner

/// Computes the complete set of pending notifications from current data:
/// dose reminders per slot, refill alerts, and appointment prep. The scheduler
/// replaces everything pending with this plan, so there is no drift or dedupe
/// bookkeeping — the plan *is* the state.
public enum NotificationPlanner {
    /// iOS caps pending local notifications at 64; leave headroom.
    public static let maxPlanned = 60

    public struct MedicationInput: Equatable {
        public let id: String
        public let name: String
        public let dosage: String
        public let schedule: String
        public let refillDue: Date?

        public init(id: String, name: String, dosage: String = "", schedule: String = "", refillDue: Date? = nil) {
            self.id = id
            self.name = name
            self.dosage = dosage
            self.schedule = schedule
            self.refillDue = refillDue
        }
    }

    public struct AppointmentInput: Equatable {
        public let id: String
        public let title: String
        public let date: Date

        public init(id: String, title: String, date: Date) {
            self.id = id
            self.title = title
            self.date = date
        }
    }

    public static func plan(
        recipientName: String? = nil,
        medications: [MedicationInput],
        appointments: [AppointmentInput],
        settings: ReminderSettings = .default,
        now: Date = .now,
        calendar: Calendar = .current,
        locale: Locale = .current
    ) -> [PlannedNotification] {
        var results: [PlannedNotification] = []

        results += doseReminders(recipientName: recipientName, medications: medications, settings: settings)
        results += refillAlerts(medications: medications, now: now, calendar: calendar)
        results += appointmentPrep(appointments: appointments, now: now, calendar: calendar, locale: locale)

        return Array(results.prefix(maxPlanned))
    }

    // MARK: Dose reminders — one repeating notification per slot, not per med

    private static func doseReminders(
        recipientName: String?,
        medications: [MedicationInput],
        settings: ReminderSettings
    ) -> [PlannedNotification] {
        var medsBySlot: [DoseSlot: [MedicationInput]] = [:]
        for med in medications {
            let schedule = MedicationScheduleParser.parse(med.schedule)
            guard schedule.isScheduled else { continue }
            for slot in schedule.slots {
                medsBySlot[slot, default: []].append(med)
            }
        }

        return DoseSlot.allCases.compactMap { slot in
            guard let meds = medsBySlot[slot], !meds.isEmpty else { return nil }
            let minutes = settings.minutes(for: slot)
            let title: String
            if let recipientName, !recipientName.isEmpty {
                title = "\(recipientName)'s \(slot.displayName.lowercased()) meds"
            } else {
                title = "\(slot.displayName) meds"
            }
            let body = meds
                .map { $0.dosage.isEmpty ? $0.name : "\($0.name) \($0.dosage)" }
                .joined(separator: " · ")
            return PlannedNotification(
                id: "dose.\(slot.rawValue)",
                title: title,
                body: body,
                trigger: .dailyAt(hour: minutes / 60, minute: minutes % 60)
            )
        }
    }

    // MARK: Refill alerts — a week out and on the due day, at 9:00

    private static func refillAlerts(
        medications: [MedicationInput],
        now: Date,
        calendar: Calendar
    ) -> [PlannedNotification] {
        var results: [(date: Date, notification: PlannedNotification)] = []

        for med in medications {
            guard let due = med.refillDue else { continue }
            let dueMorning = at(hour: 9, of: due, calendar: calendar)

            if let weekBefore = calendar.date(byAdding: .day, value: -7, to: dueMorning), weekBefore > now {
                results.append((weekBefore, PlannedNotification(
                    id: "refill.\(med.id).week",
                    title: "\(med.name) refill due in a week",
                    body: "Request it now so there's no gap in doses.",
                    trigger: .onDate(components(of: weekBefore, calendar: calendar))
                )))
            }
            if dueMorning > now {
                results.append((dueMorning, PlannedNotification(
                    id: "refill.\(med.id).due",
                    title: "\(med.name) refill is due today",
                    body: "Call the pharmacy if it hasn't been requested yet.",
                    trigger: .onDate(components(of: dueMorning, calendar: calendar))
                )))
            }
        }

        return results.sorted { $0.date < $1.date }.map(\.notification)
    }

    // MARK: Appointment prep — the evening before, at 17:00

    private static func appointmentPrep(
        appointments: [AppointmentInput],
        now: Date,
        calendar: Calendar,
        locale: Locale
    ) -> [PlannedNotification] {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeStyle = .short
        formatter.dateStyle = .none

        return appointments
            .filter { $0.date > now }
            .sorted { $0.date < $1.date }
            .compactMap { appointment in
                guard let dayBefore = calendar.date(byAdding: .day, value: -1, to: appointment.date) else { return nil }
                let prepTime = at(hour: 17, of: dayBefore, calendar: calendar)
                guard prepTime > now else { return nil }
                return PlannedNotification(
                    id: "appt.\(appointment.id)",
                    title: "\(appointment.title) is tomorrow",
                    body: "At \(formatter.string(from: appointment.date)). Bring the med list — it's on the Emergency tab.",
                    trigger: .onDate(components(of: prepTime, calendar: calendar))
                )
            }
    }

    // MARK: Helpers

    private static func at(hour: Int, of date: Date, calendar: Calendar) -> Date {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: date) ?? date
    }

    private static func components(of date: Date, calendar: Calendar) -> DateComponents {
        calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
    }
}
