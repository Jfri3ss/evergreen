import Foundation
import SwiftData

/// In-memory sample data for SwiftUI previews and tests.
@MainActor
enum PreviewData {
    static let container: ModelContainer = {
        let schema = Schema([
            CareRecipient.self, Medication.self, DoseLogEntry.self, Allergy.self,
            Condition.self, CareContact.self, InsurancePolicy.self, VaultDocument.self,
            DocumentPage.self, TimelineEntry.self, CareTask.self, CircleMember.self,
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: [config])
        seed(into: container.mainContext)
        return container
    }()

    static func seed(into context: ModelContext) {
        let mom = CareRecipient(name: "June Alvarez", relationshipLabel: "Mom")
        mom.birthDate = Calendar.current.date(byAdding: .year, value: -78, to: .now)
        mom.bloodType = "O+"
        mom.livingSituation = "Lives alone in Tucson"
        context.insert(mom)

        let metoprolol = Medication(name: "Metoprolol", dosage: "50 mg", schedule: "Twice daily")
        metoprolol.purpose = "Blood pressure"
        metoprolol.recipient = mom

        let morningDose = DoseLogEntry(slot: .morning)
        morningDose.medication = metoprolol

        let metformin = Medication(name: "Metformin", dosage: "500 mg", schedule: "With dinner")
        metformin.purpose = "Type 2 diabetes"
        metformin.recipient = mom

        let penicillin = Allergy(name: "Penicillin", severity: .severe, reaction: "Anaphylaxis")
        penicillin.recipient = mom

        let diabetes = Condition(name: "Type 2 diabetes")
        diabetes.diagnosedYear = 2018
        diabetes.recipient = mom

        let doctor = CareContact(name: "Dr. Sarah Kim", role: .primaryDoctor, phone: "520-555-0134")
        doctor.organization = "Tucson Family Medicine"
        doctor.recipient = mom

        let medicare = InsurancePolicy(carrier: "Medicare", planName: "Part B", memberID: "1EG4-TE5-MK72")
        medicare.recipient = mom

        let appointment = TimelineEntry(
            kind: .appointment,
            title: "Cardiology follow-up",
            body: "Dr. Patel — bring the updated med list.",
            date: Calendar.current.date(byAdding: .day, value: 3, to: .now) ?? .now
        )
        appointment.location = "Mercy General, Suite 210"
        appointment.authorName = "You"
        appointment.recipient = mom

        let update = TimelineEntry(
            kind: .update,
            title: "Good day today",
            body: "Walked to the mailbox and back without the cane. Mood is up.",
            date: .now
        )
        update.authorName = "Maria"
        update.recipient = mom

        let task = CareTask(title: "Refill metoprolol", dueDate: Calendar.current.date(byAdding: .day, value: 2, to: .now), assigneeName: "David")
        task.recipient = mom

        let member = CircleMember(name: "Maria Alvarez", role: .organizer)
        context.insert(member)
        let brother = CircleMember(name: "David Alvarez", role: .family)
        context.insert(brother)
    }
}
