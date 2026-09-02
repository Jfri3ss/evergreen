import SwiftUI
import SwiftData
import EvergreenCore

/// The live emergency profile: never stale because it is a view over the data,
/// not a stored artifact. One tap shares the ER handoff as PDF or plain text.
struct EmergencyProfileView: View {
    @Query private var recipients: [CareRecipient]
    @Environment(\.modelContext) private var context

    struct ExportItem: Identifiable {
        let id = UUID()
        let items: [Any]
    }

    @State private var activeEditor: EmergencyEditor?
    @State private var exportItem: ExportItem?

    private var recipient: CareRecipient? { recipients.first }

    var body: some View {
        NavigationStack {
            Group {
                if let recipient {
                    profileList(for: recipient)
                } else {
                    EmptyStateView(
                        systemImage: "cross.case",
                        title: "No profile yet",
                        message: "Complete onboarding to set up the emergency profile."
                    )
                }
            }
            .navigationTitle("Emergency")
            .toolbar {
                if let recipient {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Button {
                                exportItem = ExportItem(items: [EmergencyPDFExporter.render(for: recipient)])
                            } label: {
                                Label("Share as PDF", systemImage: "doc.richtext")
                            }
                            Button {
                                let text = EmergencySummaryFormatter.plainText(from: recipient.emergencySnapshot())
                                exportItem = ExportItem(items: [text])
                            } label: {
                                Label("Share as text", systemImage: "text.bubble")
                            }
                        } label: {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .sheet(item: $activeEditor) { editor in
                editor.view
            }
            .sheet(item: $exportItem) { item in
                ActivityView(items: item.items) {
                    ExportJanitor.sweep()
                }
            }
        }
    }

    @ViewBuilder
    private func profileList(for recipient: CareRecipient) -> some View {
        List {
            Section {
                Button {
                    activeEditor = .recipient(recipient)
                } label: {
                    identityCard(recipient)
                }
                .contentShape(Rectangle())
                .buttonStyle(.plain)
            }

            Section {
                ForEach(recipient.allergies ?? []) { allergy in
                    Button {
                        activeEditor = .allergy(recipient, allergy)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(allergy.name).font(.evergreenBody.weight(.semibold))
                                if !allergy.reaction.isEmpty {
                                    Text(allergy.reaction).font(.footnote).foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            PillTag(text: allergy.severity.rawValue, color: allergy.severity == .severe ? Theme.alert : .orange)
                        }
                    }
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
                }
                .onDelete { deleteItems(from: recipient.allergies ?? [], at: $0) }
            } header: {
                editableHeader("Allergies", systemImage: "exclamationmark.triangle.fill", editor: .allergy(recipient, nil))
            }

            Section {
                ForEach(recipient.conditions ?? []) { condition in
                    Button {
                        activeEditor = .condition(recipient, condition)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(condition.name).font(.evergreenBody.weight(.semibold))
                            if let year = condition.diagnosedYear {
                                Text("Since \(String(year))").font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
                }
                .onDelete { deleteItems(from: recipient.conditions ?? [], at: $0) }
            } header: {
                editableHeader("Conditions", systemImage: "heart.text.square.fill", editor: .condition(recipient, nil))
            }

            Section {
                ForEach((recipient.medications ?? []).filter(\.isActive)) { med in
                    Button {
                        activeEditor = .medication(recipient, med)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(med.name).font(.evergreenBody.weight(.semibold))
                                Text(med.dosage).foregroundStyle(.secondary)
                            }
                            if !med.schedule.isEmpty {
                                Text(med.schedule).font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
                }
                .onDelete { deleteItems(from: (recipient.medications ?? []).filter(\.isActive), at: $0) }
            } header: {
                editableHeader("Medications", systemImage: "pills.fill", editor: .medication(recipient, nil))
            }

            Section {
                ForEach(recipient.insurancePolicies ?? []) { policy in
                    Button {
                        activeEditor = .insurance(recipient, policy)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(policy.carrier) \(policy.planName)").font(.evergreenBody.weight(.semibold))
                            if !policy.memberID.isEmpty {
                                Text("Member ID: \(policy.memberID)").font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
                }
                .onDelete { deleteItems(from: recipient.insurancePolicies ?? [], at: $0) }
            } header: {
                editableHeader("Insurance", systemImage: "shield.lefthalf.filled", editor: .insurance(recipient, nil))
            }

            Section {
                ForEach(recipient.contacts ?? []) { contact in
                    HStack {
                        Button {
                            activeEditor = .contact(recipient, contact)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(contact.name).font(.evergreenBody.weight(.semibold))
                                Text(contact.role.rawValue + (contact.specialty.isEmpty ? "" : " · \(contact.specialty)"))
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                        .contentShape(Rectangle())
                        .buttonStyle(.plain)
                        Spacer()
                        if !contact.phone.isEmpty, let url = URL(string: "tel:\(contact.phone.filter(\.isNumber))") {
                            Link(destination: url) {
                                Image(systemName: "phone.circle.fill").font(.title2)
                            }
                        }
                    }
                }
                .onDelete { deleteItems(from: recipient.contacts ?? [], at: $0) }
            } header: {
                editableHeader("Care Team & Contacts", systemImage: "person.crop.circle.badge.checkmark", editor: .contact(recipient, nil))
            }
        }
    }

    private func identityCard(_ recipient: CareRecipient) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(recipient.name).font(.evergreenTitle)
                Spacer()
                Image(systemName: "pencil.circle")
                    .foregroundStyle(Theme.accent)
            }
            HStack(spacing: 12) {
                if let age = recipient.age {
                    PillTag(text: "\(age) yrs")
                }
                if !recipient.bloodType.isEmpty {
                    PillTag(text: recipient.bloodType, color: Theme.alert)
                }
            }
            if !recipient.livingSituation.isEmpty {
                Text(recipient.livingSituation).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func editableHeader(_ title: String, systemImage: String, editor: EmergencyEditor) -> some View {
        HStack {
            Label(title, systemImage: systemImage)
            Spacer()
            Button {
                activeEditor = editor
            } label: {
                Image(systemName: "plus.circle.fill")
            }
            .contentShape(Rectangle())
            .buttonStyle(.plain)
            .foregroundStyle(Theme.accent)
        }
    }

    private func deleteItems<T: PersistentModel>(from items: [T], at offsets: IndexSet) {
        for index in offsets {
            context.delete(items[index])
        }
    }
}

#Preview {
    EmergencyProfileView()
        .modelContainer(PreviewData.container)
}
