import SwiftUI
import SwiftData

/// Home: what needs attention now. Judged on usefulness at a glance, not engagement.
struct TodayView: View {
    @Query private var recipients: [CareRecipient]
    @Query(sort: \TimelineEntry.date, order: .reverse) private var allEntries: [TimelineEntry]
    @Query(sort: \CareTask.createdAt, order: .reverse) private var allTasks: [CareTask]

    @State private var showingSettings = false

    private var recipient: CareRecipient? { recipients.first }

    private var upcomingAppointments: [TimelineEntry] {
        let weekOut = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
        return allEntries
            .filter { $0.kind == .appointment && $0.date >= .now && $0.date <= weekOut }
            .sorted { $0.date < $1.date }
    }

    private var openTasks: [CareTask] {
        allTasks.filter { !$0.isDone }
    }

    private var recentUpdates: [TimelineEntry] {
        Array(allEntries.filter { $0.kind != .appointment || $0.date < .now }.prefix(3))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let recipient {
                        readinessCard(recipient)
                    }

                    if !upcomingAppointments.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Coming up", systemImage: "calendar")
                            ForEach(upcomingAppointments) { entry in
                                Card {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(entry.title).font(.evergreenHeadline)
                                        Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                                            .font(.footnote).foregroundStyle(.secondary)
                                        if !entry.location.isEmpty {
                                            Text(entry.location).font(.footnote).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    if !openTasks.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Open tasks", systemImage: "checklist")
                            ForEach(openTasks.prefix(4)) { task in
                                Card {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(task.title).font(.evergreenBody)
                                            if !task.assigneeName.isEmpty {
                                                Text(task.assigneeName).font(.footnote).foregroundStyle(.secondary)
                                            }
                                        }
                                        Spacer()
                                        if let due = task.dueDate {
                                            PillTag(text: due.formatted(.dateTime.month(.abbreviated).day()),
                                                    color: due < .now ? Theme.alert : Theme.accent)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    if !recentUpdates.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Latest from the circle", systemImage: "text.bubble")
                            ForEach(recentUpdates) { entry in
                                Card {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(entry.title).font(.evergreenHeadline)
                                        if !entry.body.isEmpty {
                                            Text(entry.body).font(.evergreenBody).foregroundStyle(.secondary)
                                        }
                                        Text("\(entry.authorName.isEmpty ? "Someone" : entry.authorName) · \(entry.date.formatted(.relative(presentation: .named)))")
                                            .font(.caption).foregroundStyle(.tertiary)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(greeting)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
    }

    private var greeting: String {
        if let recipient {
            return "Caring for \(recipient.displayName)"
        }
        return "Today"
    }

    private func readinessCard(_ recipient: CareRecipient) -> some View {
        let checks: [(String, Bool)] = [
            ("Medications listed", !(recipient.medications ?? []).isEmpty),
            ("Allergies recorded", !(recipient.allergies ?? []).isEmpty),
            ("Insurance on file", !(recipient.insurancePolicies ?? []).isEmpty),
            ("Care team contacts", !(recipient.contacts ?? []).isEmpty),
        ]
        let done = checks.filter(\.1).count
        let ready = done == checks.count

        return Card(tint: ready ? Theme.accentSoft : Theme.alertSoft) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: ready ? "checkmark.seal.fill" : "exclamationmark.circle.fill")
                        .foregroundStyle(ready ? Theme.accent : Theme.alert)
                    Text(ready ? "Emergency ready" : "Almost emergency ready")
                        .font(.evergreenHeadline)
                    Spacer()
                    Text("\(done)/\(checks.count)")
                        .font(.evergreenHeadline)
                        .foregroundStyle(.secondary)
                }
                if !ready {
                    ForEach(checks.filter { !$0.1 }, id: \.0) { check in
                        Label(check.0, systemImage: "circle.dashed")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

#Preview {
    TodayView()
        .environment(SubscriptionManager())
        .modelContainer(PreviewData.container)
}
