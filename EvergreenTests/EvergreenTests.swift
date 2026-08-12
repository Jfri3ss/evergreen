import XCTest
import SwiftData
@testable import Evergreen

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

    func testKeywordVaultIntelligenceFindsMemberID() {
        let doc = VaultDocument(title: "Medicare card", category: .insurance)
        doc.ocrText = "MEDICARE HEALTH INSURANCE\nName: June Alvarez\nMedicare Number: 1EG4-TE5-MK72\nPart B effective 2019"

        let intelligence = KeywordVaultIntelligence()
        let answer = intelligence.answer(question: "What is mom's Medicare number?", in: [doc])

        XCTAssertNotNil(answer)
        XCTAssertEqual(answer?.documentTitle, "Medicare card")
        XCTAssertTrue(answer?.snippet.contains("1EG4-TE5-MK72") ?? false)
    }

    func testKeywordVaultIntelligenceReturnsNilForNoMatch() {
        let doc = VaultDocument(title: "Discharge papers", category: .medical)
        doc.ocrText = "Patient discharged in stable condition."

        let intelligence = KeywordVaultIntelligence()
        let answer = intelligence.answer(question: "What is the wifi password?", in: [doc])

        XCTAssertNil(answer)
    }
}
