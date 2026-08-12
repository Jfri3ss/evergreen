import XCTest
@testable import EvergreenCore

final class EmergencySummaryTests: XCTestCase {
    func testFullSnapshotRendersAllSections() {
        let snapshot = EmergencySnapshot(
            name: "June Alvarez",
            identityLine: "DOB: Mar 3, 1948 · Age 78 · Blood type O+",
            allergies: ["Penicillin (Severe) — Anaphylaxis"],
            conditions: ["Type 2 diabetes (since 2018)"],
            medications: ["Metoprolol 50 mg — Twice daily"],
            insurance: ["Medicare Part B — Member ID 1EG4-TE5-MK72"],
            contacts: ["Dr. Sarah Kim — Primary Doctor — 520-555-0134"],
            notes: "Hard of hearing in left ear."
        )

        let text = EmergencySummaryFormatter.plainText(from: snapshot)

        XCTAssertTrue(text.hasPrefix("EMERGENCY PROFILE — June Alvarez"))
        XCTAssertTrue(text.contains("Blood type O+"))
        XCTAssertTrue(text.contains("ALLERGIES\n• Penicillin (Severe) — Anaphylaxis"))
        XCTAssertTrue(text.contains("CURRENT MEDICATIONS\n• Metoprolol 50 mg — Twice daily"))
        XCTAssertTrue(text.contains("NOTES\n• Hard of hearing in left ear."))
    }

    func testEmptyAllergiesStillRendersAllergySection() {
        let snapshot = EmergencySnapshot(name: "Frank")

        let text = EmergencySummaryFormatter.plainText(from: snapshot)

        XCTAssertTrue(text.contains("ALLERGIES\nNo known allergies recorded."))
    }

    func testEmptySectionsAreOmitted() {
        let snapshot = EmergencySnapshot(name: "Frank")

        let text = EmergencySummaryFormatter.plainText(from: snapshot)

        XCTAssertFalse(text.contains("CONDITIONS"))
        XCTAssertFalse(text.contains("INSURANCE"))
        XCTAssertFalse(text.contains("NOTES"))
    }
}
