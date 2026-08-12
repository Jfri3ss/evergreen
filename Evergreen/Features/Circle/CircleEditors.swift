import SwiftUI
import SwiftData

struct TimelineComposerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var recipients: [CareRecipient]

    @State private var kind: TimelineKind = .update
    @State private var title = ""
    @State private var bodyText = ""
    @State private var date: Date = .now
    @State private var location = ""

    var body: some View {
        NavigationStack {
            Form {
                Picker("Type", selection: $kind) {
                    ForEach(TimelineKind.composable) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                TextField("Title", text: $title)
                TextField("Details (optional)", text: $bodyText, axis: .vertical)
                    .lineLimit(3...6)

                if kind == .appointment {
                    DatePicker("When", selection: $date)
                    TextField("Location", text: $location)
                }
            }
            .navigationTitle("New Post")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post") {
                        let entry = TimelineEntry(
                            kind: kind,
                            title: title,
                            body: bodyText,
                            date: kind == .appointment ? date : .now
                        )
                        entry.location = location
                        entry.authorName = "You" // becomes the account name in v1.5
                        entry.recipient = recipients.first
                        context.insert(entry)
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }
}

struct NewTaskView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var recipients: [CareRecipient]
    @Query(sort: \CircleMember.createdAt) private var members: [CircleMember]

    @State private var title = ""
    @State private var assigneeName = ""
    @State private var hasDueDate = false
    @State private var dueDate: Date = .now

    var body: some View {
        NavigationStack {
            Form {
                TextField("Task (e.g. refill metoprolol)", text: $title)

                Picker("Assign to", selection: $assigneeName) {
                    Text("Unassigned").tag("")
                    ForEach(members) { member in
                        Text(member.name).tag(member.name)
                    }
                }

                Toggle("Due date", isOn: $hasDueDate)
                if hasDueDate {
                    DatePicker("Due", selection: $dueDate, displayedComponents: .date)
                }
            }
            .navigationTitle("New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let task = CareTask(
                            title: title,
                            dueDate: hasDueDate ? dueDate : nil,
                            assigneeName: assigneeName
                        )
                        task.recipient = recipients.first
                        context.insert(task)
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }
}

struct NewMemberView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var name = ""
    @State private var role: CircleRole = .family
    @State private var phone = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                Picker("Role", selection: $role) {
                    ForEach(CircleRole.allCases) { Text($0.rawValue).tag($0) }
                }
                TextField("Phone (optional)", text: $phone)
                    .keyboardType(.phonePad)
            }
            .navigationTitle("Add Member")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let member = CircleMember(name: name, role: role)
                        member.phone = phone
                        context.insert(member)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
}
