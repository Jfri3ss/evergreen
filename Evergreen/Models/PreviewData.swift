import Foundation
import SwiftData
import UIKit

/// In-memory sample data for SwiftUI previews, tests, and `-demoSeed` simulator walks.
@MainActor
enum PreviewData {
    static var isDemoSeedRequested: Bool {
        ProcessInfo.processInfo.arguments.contains("-demoSeed")
    }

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

    /// Skip onboarding/paywall before the first frame so RootView lands on the main tabs.
    static func applyLaunchFlagsIfRequested() {
        guard isDemoSeedRequested else { return }
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        UserDefaults.standard.set(true, forKey: "hasSeenPaywall")
    }

    static func seedIfEmpty(into context: ModelContext) {
        guard isDemoSeedRequested else { return }
        let count = (try? context.fetchCount(FetchDescriptor<CareRecipient>())) ?? 0
        guard count == 0 else { return }
        seed(into: context)
        try? context.save()
    }

    static func seed(into context: ModelContext) {
        let cal = Calendar.current
        let mom = CareRecipient(name: "June Alvarez", relationshipLabel: "Mom")
        mom.birthDate = cal.date(byAdding: .year, value: -78, to: .now)
        mom.bloodType = "O+"
        mom.livingSituation = "Lives alone in Tucson"
        context.insert(mom)

        let metoprolol = Medication(name: "Metoprolol", dosage: "50 mg", schedule: "Twice daily")
        metoprolol.purpose = "Blood pressure"
        metoprolol.pharmacy = "CVS on Grant"
        metoprolol.refillDueDate = cal.date(byAdding: .day, value: 3, to: .now)
        metoprolol.recipient = mom

        let morningDose = DoseLogEntry(slot: .morning)
        morningDose.medication = metoprolol

        let metformin = Medication(name: "Metformin", dosage: "500 mg", schedule: "With dinner")
        metformin.purpose = "Type 2 diabetes"
        metformin.recipient = mom

        let lisinopril = Medication(name: "Lisinopril", dosage: "10 mg", schedule: "Once daily in the morning")
        lisinopril.purpose = "Blood pressure"
        lisinopril.recipient = mom

        let penicillin = Allergy(name: "Penicillin", severity: .severe, reaction: "Anaphylaxis")
        penicillin.recipient = mom

        let diabetes = Condition(name: "Type 2 diabetes")
        diabetes.diagnosedYear = 2018
        diabetes.recipient = mom

        let afib = Condition(name: "Atrial fibrillation")
        afib.diagnosedYear = 2021
        afib.recipient = mom

        let doctor = CareContact(name: "Dr. Sarah Kim", role: .primaryDoctor, phone: "520-555-0134")
        doctor.organization = "Tucson Family Medicine"
        doctor.recipient = mom

        let cardiologist = CareContact(name: "Dr. Raj Patel", role: .specialist, phone: "520-555-0198")
        cardiologist.specialty = "Cardiology"
        cardiologist.organization = "Mercy Heart"
        cardiologist.recipient = mom

        let medicare = InsurancePolicy(carrier: "Medicare", planName: "Part B", memberID: "1EG4-TE5-MK72")
        medicare.recipient = mom

        let tomorrow = cal.date(byAdding: .hour, value: 26, to: .now) ?? .now
        let labs = TimelineEntry(
            kind: .appointment,
            title: "Lab work — A1C",
            body: "Fasting. Bring insurance card.",
            date: tomorrow
        )
        labs.location = "Sonora Quest, Grant Rd"
        labs.authorName = "You"
        labs.recipient = mom

        let appointment = TimelineEntry(
            kind: .appointment,
            title: "Cardiology follow-up",
            body: "Dr. Patel — bring the updated med list.",
            date: cal.date(byAdding: .day, value: 3, to: .now) ?? .now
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

        let task = CareTask(
            title: "Refill metoprolol",
            dueDate: cal.date(byAdding: .day, value: 2, to: .now),
            assigneeName: "David"
        )
        task.recipient = mom

        let ride = CareTask(
            title: "Drive Mom to labs",
            dueDate: tomorrow,
            assigneeName: "Maria Alvarez"
        )
        ride.recipient = mom

        context.insert(CircleMember(name: "Maria Alvarez", role: .organizer))
        let brother = CircleMember(name: "David Alvarez", role: .family)
        brother.phone = "520-555-0112"
        context.insert(brother)

        seedVaultDocument(
            into: context,
            recipient: mom,
            title: "Medicare card",
            category: .insurance,
            ocr: """
            MEDICARE HEALTH INSURANCE
            June Alvarez
            Member ID 1EG4-TE5-MK72
            Part B effective 01/01/2014
            """
        )
        seedVaultDocument(
            into: context,
            recipient: mom,
            title: "Discharge summary — Mercy General",
            category: .medical,
            ocr: """
            Mercy General Hospital
            Discharge summary
            Patient: June Alvarez
            Diagnosis: Atrial fibrillation, type 2 diabetes
            Follow up with Dr. Patel in 1 week.
            Continue Metoprolol 50 mg twice daily.
            """
        )
    }

    private static func seedVaultDocument(
        into context: ModelContext,
        recipient: CareRecipient,
        title: String,
        category: DocumentCategory,
        ocr: String
    ) {
        let doc = VaultDocument(title: title, category: category)
        doc.ocrText = ocr
        doc.recipient = recipient
        context.insert(doc)
        let page = DocumentPage(pageIndex: 0, imageData: placeholderPageImage(title: title, body: ocr))
        page.document = doc
    }

    private static func placeholderPageImage(title: String, body: String) -> Data {
        let size = CGSize(width: 400, height: 560)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { _ in
            UIColor.systemBackground.setFill()
            UIRectFill(CGRect(origin: .zero, size: size))
            let titleRect = CGRect(x: 24, y: 36, width: 352, height: 40)
            (title as NSString).draw(in: titleRect, withAttributes: [
                .font: UIFont.systemFont(ofSize: 20, weight: .semibold),
                .foregroundColor: UIColor.label,
            ])
            let bodyRect = CGRect(x: 24, y: 88, width: 352, height: 440)
            (body as NSString).draw(in: bodyRect, withAttributes: [
                .font: UIFont.systemFont(ofSize: 15),
                .foregroundColor: UIColor.secondaryLabel,
            ])
        }
        return image.pngData() ?? Data()
    }
}
