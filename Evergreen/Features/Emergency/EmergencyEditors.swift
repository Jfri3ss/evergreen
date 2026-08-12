import SwiftUI
import SwiftData

/// Which add-item sheet is open on the emergency profile.
enum EmergencyEditor: String, Identifiable {
    case medication, allergy, condition, insurance, contact
    var id: String { rawValue }

    @MainActor @ViewBuilder
    func view(for recipient: CareRecipient) -> some View {
        switch self {
        case .medication: MedicationEditorView(recipient: recipient)
        case .allergy: AllergyEditorView(recipient: recipient)
        case .condition: ConditionEditorView(recipient: recipient)
        case .insurance: InsuranceEditorView(recipient: recipient)
        case .contact: ContactEditorView(recipient: recipient)
        }
    }
}

struct MedicationEditorView: View {
    let recipient: CareRecipient
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var name = ""
    @State private var dosage = ""
    @State private var schedule = ""
    @State private var purpose = ""
    @State private var prescribedBy = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Medication name", text: $name)
                TextField("Dosage (e.g. 50 mg)", text: $dosage)
                TextField("Schedule (e.g. twice daily)", text: $schedule)
                TextField("What it's for", text: $purpose)
                TextField("Prescribed by", text: $prescribedBy)
            }
            .navigationTitle("Add Medication")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let med = Medication(name: name, dosage: dosage, schedule: schedule)
                        med.purpose = purpose
                        med.prescribedBy = prescribedBy
                        med.recipient = recipient
                        context.insert(med)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
}

struct AllergyEditorView: View {
    let recipient: CareRecipient
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var name = ""
    @State private var severity: AllergySeverity = .moderate
    @State private var reaction = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Allergy (e.g. Penicillin)", text: $name)
                Picker("Severity", selection: $severity) {
                    ForEach(AllergySeverity.allCases) { Text($0.rawValue).tag($0) }
                }
                TextField("Reaction (e.g. anaphylaxis)", text: $reaction)
            }
            .navigationTitle("Add Allergy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let allergy = Allergy(name: name, severity: severity, reaction: reaction)
                        allergy.recipient = recipient
                        context.insert(allergy)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
}

struct ConditionEditorView: View {
    let recipient: CareRecipient
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var name = ""
    @State private var yearText = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Condition (e.g. Type 2 diabetes)", text: $name)
                TextField("Year diagnosed (optional)", text: $yearText)
                    .keyboardType(.numberPad)
            }
            .navigationTitle("Add Condition")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let condition = Condition(name: name)
                        condition.diagnosedYear = Int(yearText)
                        condition.recipient = recipient
                        context.insert(condition)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
}

struct InsuranceEditorView: View {
    let recipient: CareRecipient
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var carrier = ""
    @State private var planName = ""
    @State private var memberID = ""
    @State private var groupNumber = ""
    @State private var phone = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Carrier (e.g. Medicare)", text: $carrier)
                TextField("Plan (e.g. Part B)", text: $planName)
                TextField("Member ID", text: $memberID)
                TextField("Group number", text: $groupNumber)
                TextField("Phone on card", text: $phone)
                    .keyboardType(.phonePad)
            }
            .navigationTitle("Add Insurance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let policy = InsurancePolicy(carrier: carrier, planName: planName, memberID: memberID)
                        policy.groupNumber = groupNumber
                        policy.phone = phone
                        policy.recipient = recipient
                        context.insert(policy)
                        dismiss()
                    }
                    .disabled(carrier.isEmpty)
                }
            }
        }
    }
}

struct ContactEditorView: View {
    let recipient: CareRecipient
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var name = ""
    @State private var role: ContactRole = .primaryDoctor
    @State private var specialty = ""
    @State private var phone = ""
    @State private var organization = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                Picker("Role", selection: $role) {
                    ForEach(ContactRole.allCases) { Text($0.rawValue).tag($0) }
                }
                TextField("Specialty (optional)", text: $specialty)
                TextField("Phone", text: $phone)
                    .keyboardType(.phonePad)
                TextField("Organization (optional)", text: $organization)
            }
            .navigationTitle("Add Contact")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let contact = CareContact(name: name, role: role, phone: phone)
                        contact.specialty = specialty
                        contact.organization = organization
                        contact.recipient = recipient
                        context.insert(contact)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
}
