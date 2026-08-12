import Foundation

/// A nudge on the Today screen: something that needs attention before it becomes
/// a 2 a.m. problem. Deliberately few kinds — this is not a notification firehose.
public struct CareInsight: Equatable {
    public enum Kind: Equatable {
        case refillDue
        case missingInfo
        case appointmentPrep
        case doseTracking
    }

    public let kind: Kind
    public let title: String
    public let detail: String

    public init(kind: Kind, title: String, detail: String) {
        self.kind = kind
        self.title = title
        self.detail = detail
    }
}

public enum CareInsightEngine {
    public struct MedicationInfo {
        public let name: String
        public let dosage: String
        public let schedule: String
        public let refillDue: Date?

        public init(name: String, dosage: String = "", schedule: String = "", refillDue: Date? = nil) {
            self.name = name
            self.dosage = dosage
            self.schedule = schedule
            self.refillDue = refillDue
        }
    }

    public struct AppointmentInfo {
        public let title: String
        public let date: Date

        public init(title: String, date: Date) {
            self.title = title
            self.date = date
        }
    }

    public static func insights(
        medications: [MedicationInfo],
        appointments: [AppointmentInfo],
        lastDoseLoggedAt: Date? = nil,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [CareInsight] {
        var results: [CareInsight] = []

        for med in medications {
            guard let due = med.refillDue else { continue }
            let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: due)).day ?? 0
            if days < 0 {
                results.append(CareInsight(
                    kind: .refillDue,
                    title: "\(med.name) refill is overdue",
                    detail: "Was due \(-days) day\(days == -1 ? "" : "s") ago. Call the pharmacy today."
                ))
            } else if days <= 7 {
                results.append(CareInsight(
                    kind: .refillDue,
                    title: "\(med.name) refill due \(days == 0 ? "today" : "in \(days) day\(days == 1 ? "" : "s")")",
                    detail: "Request it now so there's no gap in doses."
                ))
            }
        }

        // Only nudge families that use dose tracking (lastDoseLoggedAt exists) and
        // have meds with a daily rhythm — never nag someone into a feature.
        if let lastLog = lastDoseLoggedAt,
           medications.contains(where: { MedicationScheduleParser.parse($0.schedule).isScheduled }) {
            let days = calendar.dateComponents(
                [.day],
                from: calendar.startOfDay(for: lastLog),
                to: calendar.startOfDay(for: now)
            ).day ?? 0
            if days >= 3 {
                results.append(CareInsight(
                    kind: .doseTracking,
                    title: "No doses marked in \(days) days",
                    detail: "If someone else is handling meds, ask how it's going. The checklist is below."
                ))
            }
        }

        for appointment in appointments {
            let hours = calendar.dateComponents([.hour], from: now, to: appointment.date).hour ?? 0
            if hours >= 0 && hours <= 48 {
                results.append(CareInsight(
                    kind: .appointmentPrep,
                    title: "\(appointment.title) is coming up",
                    detail: "Bring the medication list — share it from the Emergency tab."
                ))
            }
        }

        let incomplete = medications.filter { $0.dosage.isEmpty || $0.schedule.isEmpty }
        if !incomplete.isEmpty {
            let names = incomplete.prefix(3).map(\.name).joined(separator: ", ")
            results.append(CareInsight(
                kind: .missingInfo,
                title: "Some medications are missing details",
                detail: "\(names): add dosage and schedule so the emergency profile is complete."
            ))
        }

        return results
    }
}
