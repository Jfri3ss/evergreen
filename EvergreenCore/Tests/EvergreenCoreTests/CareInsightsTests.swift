import XCTest
@testable import EvergreenCore

final class CareInsightsTests: XCTestCase {
    private let calendar = Calendar.current
    private var now: Date { Date(timeIntervalSince1970: 1_770_000_000) } // fixed for determinism

    private func days(_ n: Int) -> Date {
        calendar.date(byAdding: .day, value: n, to: now)!
    }

    func testRefillDueSoonProducesInsight() {
        let insights = CareInsightEngine.insights(
            medications: [.init(name: "Metoprolol", dosage: "50 mg", schedule: "Daily", refillDue: days(3))],
            appointments: [],
            now: now
        )

        XCTAssertEqual(insights.count, 1)
        XCTAssertEqual(insights[0].kind, .refillDue)
        XCTAssertTrue(insights[0].title.contains("Metoprolol refill due in 3 days"))
    }

    func testOverdueRefillIsUrgent() {
        let insights = CareInsightEngine.insights(
            medications: [.init(name: "Metformin", dosage: "500 mg", schedule: "Daily", refillDue: days(-2))],
            appointments: [],
            now: now
        )

        XCTAssertEqual(insights[0].kind, .refillDue)
        XCTAssertTrue(insights[0].title.contains("overdue"))
        XCTAssertTrue(insights[0].detail.contains("2 days ago"))
    }

    func testDistantRefillProducesNothing() {
        let insights = CareInsightEngine.insights(
            medications: [.init(name: "Metoprolol", dosage: "50 mg", schedule: "Daily", refillDue: days(30))],
            appointments: [],
            now: now
        )

        XCTAssertTrue(insights.isEmpty)
    }

    func testImminentAppointmentSuggestsPrep() {
        let insights = CareInsightEngine.insights(
            medications: [],
            appointments: [.init(title: "Cardiology follow-up", date: days(1))],
            now: now
        )

        XCTAssertEqual(insights[0].kind, .appointmentPrep)
        XCTAssertTrue(insights[0].detail.contains("medication list"))
    }

    func testIncompleteMedicationsGetHygieneNudge() {
        let insights = CareInsightEngine.insights(
            medications: [
                .init(name: "Lisinopril", dosage: "", schedule: "Daily"),
                .init(name: "Metformin", dosage: "500 mg", schedule: "With dinner"),
            ],
            appointments: [],
            now: now
        )

        XCTAssertEqual(insights.count, 1)
        XCTAssertEqual(insights[0].kind, .missingInfo)
        XCTAssertTrue(insights[0].detail.contains("Lisinopril"))
        XCTAssertFalse(insights[0].detail.contains("Metformin"))
    }

    func testStaleDoseLogProducesInsight() {
        let insights = CareInsightEngine.insights(
            medications: [.init(name: "Metoprolol", dosage: "50 mg", schedule: "Twice daily")],
            appointments: [],
            lastDoseLoggedAt: days(-4),
            now: now
        )

        XCTAssertEqual(insights.count, 1)
        XCTAssertEqual(insights[0].kind, .doseTracking)
        XCTAssertTrue(insights[0].title.contains("4 days"))
    }

    func testRecentDoseLogProducesNothing() {
        let insights = CareInsightEngine.insights(
            medications: [.init(name: "Metoprolol", dosage: "50 mg", schedule: "Twice daily")],
            appointments: [],
            lastDoseLoggedAt: days(-1),
            now: now
        )

        XCTAssertTrue(insights.isEmpty)
    }

    func testNeverLoggedNeverNags() {
        let insights = CareInsightEngine.insights(
            medications: [.init(name: "Metoprolol", dosage: "50 mg", schedule: "Twice daily")],
            appointments: [],
            lastDoseLoggedAt: nil,
            now: now
        )

        XCTAssertTrue(insights.isEmpty)
    }

    func testOnlyAsNeededMedsDontTriggerDoseInsight() {
        let insights = CareInsightEngine.insights(
            medications: [.init(name: "Nitroglycerin", dosage: "0.4 mg", schedule: "As needed")],
            appointments: [],
            lastDoseLoggedAt: days(-10),
            now: now
        )

        XCTAssertTrue(insights.isEmpty)
    }

    func testSnapshotCodableRoundTrip() throws {
        let snapshot = EmergencySnapshot(
            name: "June Alvarez",
            identityLine: "Age 78 · Blood type O+",
            allergies: ["Penicillin (Severe)"],
            medications: ["Metoprolol 50 mg"]
        )

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(EmergencySnapshot.self, from: data)

        XCTAssertEqual(decoded, snapshot)
    }
}
