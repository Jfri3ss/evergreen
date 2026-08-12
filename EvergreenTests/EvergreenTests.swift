import XCTest
import SwiftData
import EvergreenCore
@testable import Evergreen

// Pure-logic tests (parsers, vault intelligence, summary formatting) live in
// EvergreenCore/Tests and run on any platform. These tests cover the SwiftData layer.
@MainActor
final class EvergreenTests: XCTestCase {
    private func makeContext() throws -> ModelContext {
        let schema = Schema([
            CareRecipient.self, Medication.self, Allergy.self, Condition.self,
            CareContact.self, InsurancePolicy.self, VaultDocument.self,
            DocumentPage.self, TimelineEntry.self, CareTask.self, CircleMember.self,
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        return container.mainContext
    }

    func testRecipientRelationshipsRoundTrip() throws {
        let context = try makeContext()
        let mom = CareRecipient(name: "June", relationshipLabel: "Mom")
        context.insert(mom)

        let med = Medication(name: "Metoprolol", dosage: "50 mg", schedule: "Twice daily")
        med.recipient = mom
        let allergy = Allergy(name: "Penicillin", severity: .severe, reaction: "Anaphylaxis")
        allergy.recipient = mom
        try context.save()

        let recipients = try context.fetch(FetchDescriptor<CareRecipient>())
        XCTAssertEqual(recipients.count, 1)
        XCTAssertEqual(recipients.first?.medications?.count, 1)
        XCTAssertEqual(recipients.first?.allergies?.first?.severity, .severe)
        XCTAssertEqual(recipients.first?.displayName, "Mom")
    }

    func testCascadeDeleteRemovesChildren() throws {
        let context = try makeContext()
        let dad = CareRecipient(name: "Frank")
        context.insert(dad)
        let med = Medication(name: "Lisinopril", dosage: "10 mg", schedule: "Daily")
        med.recipient = dad
        try context.save()

        context.delete(dad)
        try context.save()

        XCTAssertEqual(try context.fetch(FetchDescriptor<Medication>()).count, 0)
    }

    func testEmergencySnapshotMapsRecipientData() throws {
        let context = try makeContext()
        let mom = CareRecipient(name: "June Alvarez", relationshipLabel: "Mom")
        mom.bloodType = "O+"
        context.insert(mom)
        let allergy = Allergy(name: "Penicillin", severity: .severe, reaction: "Anaphylaxis")
        allergy.recipient = mom
        let med = Medication(name: "Metoprolol", dosage: "50 mg", schedule: "Twice daily")
        med.recipient = mom
        try context.save()

        let snapshot = mom.emergencySnapshot()

        XCTAssertEqual(snapshot.name, "June Alvarez")
        XCTAssertTrue(snapshot.identityLine.contains("O+"))
        XCTAssertEqual(snapshot.allergies, ["Penicillin (Severe) — Anaphylaxis"])
        XCTAssertEqual(snapshot.medications, ["Metoprolol 50 mg — Twice daily"])
    }
}
