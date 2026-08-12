import XCTest
@testable import EvergreenCore

final class NotificationPlannerTests: XCTestCase {
    private let calendar = Calendar.current
    private var now: Date { Date(timeIntervalSince1970: 1_770_000_000) } // fixed for determinism

    private func days(_ n: Int) -> Date {
        calendar.date(byAdding: .day, value: n, to: now)!
    }

    private func plan(
        recipientName: String? = "Mom",
        medications: [NotificationPlanner.MedicationInput] = [],
        appointments: [NotificationPlanner.AppointmentInput] = [],
        settings: ReminderSettings = .default
    ) -> [PlannedNotification] {
        NotificationPlanner.plan(
            recipientName: recipientName,
            medications: medications,
            appointments: appointments,
            settings: settings,
            now: now,
            calendar: calendar,
            locale: Locale(identifier: "en_US")
        )
    }

    // MARK: Dose reminders

    func testDosesGroupIntoOneNotificationPerSlot() {
        let result = plan(medications: [
            .init(id: "m1", name: "Metoprolol", dosage: "50 mg", schedule: "Twice daily"),
            .init(id: "m2", name: "Metformin", dosage: "500 mg", schedule: "With dinner"),
        ])

        XCTAssertEqual(result.map(\.id), ["dose.morning", "dose.evening"])
        XCTAssertEqual(result[0].title, "Mom's morning meds")
        XCTAssertEqual(result[0].body, "Metoprolol 50 mg")
        XCTAssertEqual(result[0].trigger, .dailyAt(hour: 8, minute: 0))
        // Evening: both meds, one notification.
        XCTAssertEqual(result[1].body, "Metoprolol 50 mg · Metformin 500 mg")
        XCTAssertEqual(result[1].trigger, .dailyAt(hour: 18, minute: 0))
    }

    func testCustomSlotTimesAreRespected() {
        let settings = ReminderSettings(slotMinutes: [.morning: 7 * 60 + 15])
        let result = plan(
            medications: [.init(id: "m1", name: "Lisinopril", schedule: "Daily")],
            settings: settings
        )

        XCTAssertEqual(result[0].trigger, .dailyAt(hour: 7, minute: 15))
    }

    func testAsNeededAndNonDailyMedsGetNoDoseReminder() {
        let result = plan(medications: [
            .init(id: "m1", name: "Nitroglycerin", schedule: "As needed"),
            .init(id: "m2", name: "Alendronate", schedule: "Once weekly"),
        ])

        XCTAssertTrue(result.isEmpty)
    }

    func testNoRecipientNameUsesPlainTitle() {
        let result = plan(recipientName: nil, medications: [
            .init(id: "m1", name: "Lisinopril", schedule: "Daily"),
        ])

        XCTAssertEqual(result[0].title, "Morning meds")
    }

    // MARK: Refill alerts

    func testRefillTenDaysOutGetsWeekBeforeAndDueDayAlerts() {
        let result = plan(medications: [
            .init(id: "m1", name: "Metoprolol", schedule: "", refillDue: days(10)),
        ])

        XCTAssertEqual(result.map(\.id), ["refill.m1.week", "refill.m1.due"])
        XCTAssertTrue(result[0].title.contains("due in a week"))
        XCTAssertTrue(result[1].title.contains("due today"))

        // Both fire at 9:00 local.
        for notification in result {
            guard case .onDate(let comps) = notification.trigger else {
                return XCTFail("expected one-shot trigger")
            }
            XCTAssertEqual(comps.hour, 9)
        }
    }

    func testRefillThreeDaysOutSkipsWeekBeforeAlert() {
        let result = plan(medications: [
            .init(id: "m1", name: "Metoprolol", schedule: "", refillDue: days(3)),
        ])

        XCTAssertEqual(result.map(\.id), ["refill.m1.due"])
    }

    func testPastRefillGetsNoAlert() {
        let result = plan(medications: [
            .init(id: "m1", name: "Metoprolol", schedule: "", refillDue: days(-2)),
        ])

        XCTAssertTrue(result.isEmpty)
    }

    // MARK: Appointment prep

    func testAppointmentGetsEveningBeforePrep() {
        let apptDate = calendar.date(bySettingHour: 14, minute: 0, second: 0, of: days(3))!
        let result = plan(appointments: [
            .init(id: "a1", title: "Cardiology follow-up", date: apptDate),
        ])

        XCTAssertEqual(result.map(\.id), ["appt.a1"])
        XCTAssertEqual(result[0].title, "Cardiology follow-up is tomorrow")
        XCTAssertTrue(result[0].body.contains("2:00"), "body was: \(result[0].body)")

        guard case .onDate(let comps) = result[0].trigger else {
            return XCTFail("expected one-shot trigger")
        }
        XCTAssertEqual(comps.hour, 17)
        let expectedDay = calendar.dateComponents([.day], from: days(2)).day
        XCTAssertEqual(comps.day, expectedDay)
    }

    func testPastAndImminentAppointmentsGetNoPrep() {
        // Past appointment: never. Appointment whose "evening before" already
        // passed (e.g. tomorrow morning when it's already past 17:00 today,
        // or literally in an hour): skip rather than fire instantly.
        let inOneHour = calendar.date(byAdding: .hour, value: 1, to: now)!
        let result = plan(appointments: [
            .init(id: "a1", title: "Past visit", date: days(-1)),
            .init(id: "a2", title: "Very soon", date: inOneHour),
        ])

        XCTAssertTrue(result.isEmpty)
    }

    // MARK: Cap

    func testPlanIsCappedUnderTheSystemLimit() {
        let appointments = (0..<100).map {
            NotificationPlanner.AppointmentInput(
                id: "a\($0)",
                title: "Visit \($0)",
                date: calendar.date(bySettingHour: 10, minute: 0, second: 0, of: days($0 + 2))!
            )
        }
        let result = plan(appointments: appointments)

        XCTAssertEqual(result.count, NotificationPlanner.maxPlanned)
        // Doses and refills outrank appointments; appointments are soonest-first.
        XCTAssertEqual(result.first?.id, "appt.a0")
    }
}
