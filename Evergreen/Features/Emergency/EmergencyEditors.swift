import SwiftUI
import SwiftData
import EvergreenCore

/// Which editor sheet is open on the emergency profile. Each case carries the
/// recipient and, when editing, the existing item (nil means "add new").
enum EmergencyEditor: Identifiable {
    case recipient(CareRecipient)
    case medication(CareRecipient, Medication?)
    case allergy(CareRecipient, Allergy?)
    case condition(CareRecipient, Condition?)
    case insurance(CareRecipient, InsurancePolicy?)
    case contact(CareRecipient, CareContact?)

    var id: String {
        switch self {
        case .recipient: "recipient"
        case .medication(_, let item): "medication-\(item.map { "\($0.persistentModelID)" } ?? "new")"
        case .allergy(_, let item): "allergy-\(item.map { "\($0.persistentModelID)" } ?? "new")"
        case .condition(_, let item): "condition-\(item.map { "\($0.persistentModelID)" } ?? "new")"
        case .insurance(_, let item): "insurance-\(item.map { "\($0.persistentModelID)" } ?? "new")"
        case .contact(_, let item): "contact-\(item.map { "\($0.persistentModelID)" } ?? "new")"
        }
    }

    @MainActor @ViewBuilder
    var view: some View {
        switch self {
        case .recipient(let recipient):
            RecipientEditorView(recipient: recipient)
        case .medication(let recipient, let item):
            MedicationEditorView(recipient: recipient, existing: item)
        case .allergy(let recipient, let item):
            AllergyEditorView(recipient: recipient, existing: item)
        case .condition(let recipient, let item):
            ConditionEditorView(recipient: recipient, existing: item)
        case .insurance(let recipient, let item):
            InsuranceEditorView(recipient: recipient, existing: item)
        case .contact(let recipient, let item):
            ContactEditorView(recipient: recipient, existing: item)
        }
    }
}

/// Shared chrome for add/edit forms: title, cancel, save.
private struct EditorScaffold<Content: View>: View {
    let title: String
    let isNew: Bool
    let canSave: Bool
    let onSave: () -> Void
    @ViewBuilder var content: Content

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form { content }
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(isNew ? "Add" : "Save") {
                            onSave()
                            dismiss()
                        }
                        .disabled(!canSave)
                    }
                }
        }
    }
}

struct RecipientEditorView: View {
    let recipient: CareRecipient

    @State private var name: String
    @State private var relationshipLabel: String
    @State private var hasBirthDate: Bool
    @State private var birthDate: Date
    @State private var bloodType: String
    @State private var livingSituation: String
    @State private var notes: String

    init(recipient: CareRecipient) {
        self.recipient = recipient
        _name = State(initialValue: recipient.name)
        _relationshipLabel = State(initialValue: recipient.relationshipLabel)
        _hasBirthDate = State(initialValue: recipient.birthDate != nil)
        _birthDate = State(initialValue: recipient.birthDate
            ?? Calendar.current.date(byAdding: .year, value: -75, to: .now) ?? .now)
        _bloodType = State(initialValue: recipient.bloodType)
        _livingSituation = State(initialValue: recipient.livingSituation)
        _notes = State(initialValue: recipient.notes)
    }

    var body: some View {
        EditorScaffold(title: "Edit Profile", isNew: false, canSave: !name.isEmpty, onSave: save) {
            TextField("Name", text: $name)
            TextField("What you call them (e.g. Mom)", text: $relationshipLabel)
            Toggle("Date of birth", isOn: $hasBirthDate)
            if hasBirthDate {
                DatePicker("Born", selection: $birthDate, displayedComponents: .date)
            }
            TextField("Blood type (e.g. O+)", text: $bloodType)
            TextField("Living situation", text: $livingSituation)
            Section("Notes for responders") {
                TextField("e.g. hard of hearing in left ear", text: $notes, axis: .vertical)
                    .lineLimit(2...5)
            }
        }
    }

    private func save() {
        recipient.name = name
        recipient.relationshipLabel = relationshipLabel
        recipient.birthDate = hasBirthDate ? birthDate : nil
        recipient.bloodType = bloodType
        recipient.livingSituation = livingSituation
        recipient.notes = notes
    }
}

struct MedicationEditorView: View {
    let recipient: CareRecipient
    let existing: Medication?
    @Environment(\.modelContext) private var context

    @State private var name: String
    @State private var dosage: String
    @State private var schedule: String
    @State private var purpose: String
    @State private var prescribedBy: String
    @State private var isActive: Bool
    @State private var tracksRefills: Bool
    @State private var refillDueDate: Date

    init(recipient: CareRecipient, existing: Medication? = nil) {
        self.recipient = recipient
        self.existing = existing
        _name = State(initialValue: existing?.name ?? "")
        _dosage = State(initialValue: existing?.dosage ?? "")
        _schedule = State(initialValue: existing?.schedule ?? "")
        _purpose = State(initialValue: existing?.purpose ?? "")
        _prescribedBy = State(initialValue: existing?.prescribedBy ?? "")
        _isActive = State(initialValue: existing?.isActive ?? true)
        _tracksRefills = State(initialValue: existing?.refillDueDate != nil)
        _refillDueDate = State(initialValue: existing?.refillDueDate
            ?? Calendar.current.date(byAdding: .day, value: 30, to: .now) ?? .now)
    }

    var body: some View {
        EditorScaffold(
            title: existing == nil ? "Add Medication" : "Edit Medication",
            isNew: existing == nil,
            canSave: !name.isEmpty,
            onSave: save
        ) {
            Section {
                TextField("Medication name", text: $name)
                TextField("Dosage (e.g. 50 mg)", text: $dosage)
                TextField("Schedule (e.g. twice daily)", text: $schedule)
                TextField("What it's for", text: $purpose)
                TextField("Prescribed by", text: $prescribedBy)
            } footer: {
                if !schedule.isEmpty {
                    Text(schedulePreview)
                }
            }
            Section {
                Toggle("Track refills", isOn: $tracksRefills)
                if tracksRefills {
                    DatePicker("Next refill due", selection: $refillDueDate, displayedComponents: .date)
                }
            } footer: {
                Text("You'll see a nudge on Today when a refill is a week out.")
            }
            if existing != nil {
                Toggle("Currently taking", isOn: $isActive)
            }
        }
    }

    /// Live feedback on how the free-text schedule lands on the Today checklist.
    private var schedulePreview: String {
        let parsed = MedicationScheduleParser.parse(schedule)
        if parsed.asNeeded {
            return "Shown on Today as: as needed (not tracked)."
        }
        if parsed.slots.isEmpty {
            return "Not a daily schedule — won't appear on the Today checklist."
        }
        let names = parsed.slots.map(\.displayName).joined(separator: ", ")
        return "Shown on Today's checklist: \(names)."
    }

    private func save() {
        let med = existing ?? Medication()
        med.name = name
        med.dosage = dosage
        med.schedule = schedule
        med.purpose = purpose
        med.prescribedBy = prescribedBy
        med.refillDueDate = tracksRefills ? refillDueDate : nil
        med.isActive = isActive
        if existing == nil {
            med.recipient = recipient
            context.insert(med)
        }
    }
}

struct AllergyEditorView: View {
    let recipient: CareRecipient
    let existing: Allergy?
    @Environment(\.modelContext) private var context

    @State private var name: String
    @State private var severity: AllergySeverity
    @State private var reaction: String

    init(recipient: CareRecipient, existing: Allergy? = nil) {
        self.recipient = recipient
        self.existing = existing
        _name = State(initialValue: existing?.name ?? "")
        _severity = State(initialValue: existing?.severity ?? .moderate)
        _reaction = State(initialValue: existing?.reaction ?? "")
    }

    var body: some View {
        EditorScaffold(
            title: existing == nil ? "Add Allergy" : "Edit Allergy",
            isNew: existing == nil,
            canSave: !name.isEmpty,
            onSave: save
        ) {
            TextField("Allergy (e.g. Penicillin)", text: $name)
            Picker("Severity", selection: $severity) {
                ForEach(AllergySeverity.allCases) { Text($0.rawValue).tag($0) }
            }
            TextField("Reaction (e.g. anaphylaxis)", text: $reaction)
        }
    }

    private func save() {
        let allergy = existing ?? Allergy()
        allergy.name = name
        allergy.severity = severity
        allergy.reaction = reaction
        if existing == nil {
            allergy.recipient = recipient
            context.insert(allergy)
        }
    }
}

struct ConditionEditorView: View {
    let recipient: CareRecipient
    let existing: Condition?
    @Environment(\.modelContext) private var context

    @State private var name: String
    @State private var yearText: String
    @State private var notes: String

    init(recipient: CareRecipient, existing: Condition? = nil) {
        self.recipient = recipient
        self.existing = existing
        _name = State(initialValue: existing?.name ?? "")
        _yearText = State(initialValue: existing?.diagnosedYear.map(String.init) ?? "")
        _notes = State(initialValue: existing?.notes ?? "")
    }

    var body: some View {
        EditorScaffold(
            title: existing == nil ? "Add Condition" : "Edit Condition",
            isNew: existing == nil,
            canSave: !name.isEmpty,
            onSave: save
        ) {
            TextField("Condition (e.g. Type 2 diabetes)", text: $name)
            TextField("Year diagnosed (optional)", text: $yearText)
                .keyboardType(.numberPad)
            TextField("Notes (optional)", text: $notes)
        }
    }

    private func save() {
        let condition = existing ?? Condition()
        condition.name = name
        condition.diagnosedYear = Int(yearText)
        condition.notes = notes
        if existing == nil {
            condition.recipient = recipient
            context.insert(condition)
        }
    }
}

struct InsuranceEditorView: View {
    let recipient: CareRecipient
    let existing: InsurancePolicy?
    @Environment(\.modelContext) private var context

    @State private var carrier: String
    @State private var planName: String
    @State private var memberID: String
    @State private var groupNumber: String
    @State private var phone: String

    init(recipient: CareRecipient, existing: InsurancePolicy? = nil) {
        self.recipient = recipient
        self.existing = existing
        _carrier = State(initialValue: existing?.carrier ?? "")
        _planName = State(initialValue: existing?.planName ?? "")
        _memberID = State(initialValue: existing?.memberID ?? "")
        _groupNumber = State(initialValue: existing?.groupNumber ?? "")
        _phone = State(initialValue: existing?.phone ?? "")
    }

    var body: some View {
        EditorScaffold(
            title: existing == nil ? "Add Insurance" : "Edit Insurance",
            isNew: existing == nil,
            canSave: !carrier.isEmpty,
            onSave: save
        ) {
            TextField("Carrier (e.g. Medicare)", text: $carrier)
            TextField("Plan (e.g. Part B)", text: $planName)
            TextField("Member ID", text: $memberID)
            TextField("Group number", text: $groupNumber)
            TextField("Phone on card", text: $phone)
                .keyboardType(.phonePad)
        }
    }

    private func save() {
        let policy = existing ?? InsurancePolicy()
        policy.carrier = carrier
        policy.planName = planName
        policy.memberID = memberID
        policy.groupNumber = groupNumber
        policy.phone = phone
        if existing == nil {
            policy.recipient = recipient
            context.insert(policy)
        }
    }
}

struct ContactEditorView: View {
    let recipient: CareRecipient
    let existing: CareContact?
    @Environment(\.modelContext) private var context

    @State private var name: String
    @State private var role: ContactRole
    @State private var specialty: String
    @State private var phone: String
    @State private var organization: String
    @State private var showingContactPicker = false

    init(recipient: CareRecipient, existing: CareContact? = nil) {
        self.recipient = recipient
        self.existing = existing
        _name = State(initialValue: existing?.name ?? "")
        _role = State(initialValue: existing?.role ?? .primaryDoctor)
        _specialty = State(initialValue: existing?.specialty ?? "")
        _phone = State(initialValue: existing?.phone ?? "")
        _organization = State(initialValue: existing?.organization ?? "")
    }

    var body: some View {
        EditorScaffold(
            title: existing == nil ? "Add Contact" : "Edit Contact",
            isNew: existing == nil,
            canSave: !name.isEmpty,
            onSave: save
        ) {
            Button {
                showingContactPicker = true
            } label: {
                Label("Choose from Contacts", systemImage: "person.crop.circle.badge.plus")
            }
            .sheet(isPresented: $showingContactPicker) {
                ContactPickerView { picked in
                    if !picked.name.isEmpty { name = picked.name }
                    if !picked.phone.isEmpty { phone = picked.phone }
                    if !picked.organization.isEmpty { organization = picked.organization }
                }
            }
            TextField("Name", text: $name)
            Picker("Role", selection: $role) {
                ForEach(ContactRole.allCases) { Text($0.rawValue).tag($0) }
            }
            TextField("Specialty (optional)", text: $specialty)
            TextField("Phone", text: $phone)
                .keyboardType(.phonePad)
            TextField("Organization (optional)", text: $organization)
        }
    }

    private func save() {
        let contact = existing ?? CareContact()
        contact.name = name
        contact.role = role
        contact.specialty = specialty
        contact.phone = phone
        contact.organization = organization
        if existing == nil {
            contact.recipient = recipient
            context.insert(contact)
        }
    }
}
