import Foundation
import UserNotifications
import EvergreenCore

/// Thin bridge between NotificationPlanner (pure logic, EvergreenCore) and
/// UNUserNotificationCenter. Strategy: on every refresh, wipe our pending
/// notifications and schedule the current plan — the plan is the state, so
/// there is no dedupe or drift bookkeeping.
///
/// All notifications are local. Nothing here talks to a server.
enum NotificationScheduler {
    static let enabledKey = "reminders.enabled"
    static let promptDismissedKey = "reminders.promptDismissed"

    static func slotMinutesKey(_ slot: DoseSlot) -> String {
        "reminders.slot.\(slot.rawValue)"
    }

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    /// Slot times from Settings, falling back to the opinionated defaults.
    static func currentSettings() -> ReminderSettings {
        var minutes: [DoseSlot: Int] = [:]
        for slot in DoseSlot.allCases {
            // object(forKey:) so a stored midnight (0) isn't mistaken for "unset".
            let stored = UserDefaults.standard.object(forKey: slotMinutesKey(slot)) as? Int
            minutes[slot] = stored ?? ReminderSettings.defaultSlotMinutes[slot]
        }
        return ReminderSettings(slotMinutes: minutes.compactMapValues { $0 })
    }

    /// Asks for permission and, if granted, turns reminders on and schedules.
    /// Returns false when the user declined the system prompt.
    @MainActor
    static func enable(for recipient: CareRecipient?) async -> Bool {
        let granted = (try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted else { return false }
        UserDefaults.standard.set(true, forKey: enabledKey)
        await refresh(for: recipient)
        return true
    }

    static func disable() {
        UserDefaults.standard.set(false, forKey: enabledKey)
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    @MainActor
    static func refreshIfEnabled(for recipient: CareRecipient?) async {
        guard isEnabled else { return }
        await refresh(for: recipient)
    }

    /// Rebuilds the full pending set from current data.
    @MainActor
    static func refresh(for recipient: CareRecipient?) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard let recipient else { return }

        let medications = (recipient.medications ?? []).filter(\.isActive).map {
            NotificationPlanner.MedicationInput(
                id: $0.uuid.uuidString,
                name: $0.name,
                dosage: $0.dosage,
                schedule: $0.schedule,
                refillDue: $0.refillDueDate
            )
        }
        let appointments = (recipient.timeline ?? [])
            .filter { $0.kind == .appointment && $0.date > .now }
            .map {
                NotificationPlanner.AppointmentInput(
                    id: $0.createdAt.timeIntervalSince1970.description,
                    title: $0.title,
                    date: $0.date
                )
            }

        let plan = NotificationPlanner.plan(
            recipientName: recipient.displayName,
            medications: medications,
            appointments: appointments,
            settings: currentSettings()
        )

        for planned in plan {
            let content = UNMutableNotificationContent()
            content.title = planned.title
            content.body = planned.body
            content.sound = .default

            let trigger: UNCalendarNotificationTrigger
            switch planned.trigger {
            case .dailyAt(let hour, let minute):
                var components = DateComponents()
                components.hour = hour
                components.minute = minute
                trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            case .onDate(let components):
                trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            }

            try? await center.add(UNNotificationRequest(
                identifier: planned.id,
                content: content,
                trigger: trigger
            ))
        }
    }
}
