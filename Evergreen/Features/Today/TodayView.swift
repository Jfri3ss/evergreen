import SwiftUI
import SwiftData
import EvergreenCore

/// Home: what needs attention now. Judged on usefulness at a glance, not engagement.
struct TodayView: View {
    @Query private var recipients: [CareRecipient]
    @Query(sort: \TimelineEntry.date, order: .reverse) private var allEntries: [TimelineEntry]
    @Query(sort: \CareTask.createdAt, order: .reverse) private var allTasks: [CareTask]
    @Query(sort: \DoseLogEntry.takenAt, order: .reverse) private var doseLog: [DoseLogEntry]

    @State private var showingSettings = false
    @State private var showingScribe = false
    @State private var calendarDraft: CalendarEventDraft?
    @Environment(AppNavigation.self) private var navigation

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

    private var insights: [CareInsight] {
        guard let recipient else { return [] }
        let meds = (recipient.medications ?? []).filter(\.isActive).map {
            CareInsightEngine.MedicationInfo(
                name: $0.name, dosage: $0.dosage, schedule: $0.schedule, refillDue: $0.refillDueDate
            )
        }
        let appointments = upcomingAppointments.map {
            CareInsightEngine.AppointmentInfo(title: $0.title, date: $0.date)
        }
        return CareInsightEngine.insights(
            medications: meds,
            appointments: appointments,
            lastDoseLoggedAt: doseLog.first?.takenAt
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let recipient {
                        readinessCard(recipient)
                    }

                    if !insights.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Needs attention", systemImage: "bell.badge")
                            ForEach(Array(insights.enumerated()), id: \.offset) { _, insight in
                                Card(tint: insight.kind == .refillDue ? Theme.alertSoft : Theme.accentSoft) {
                                    HStack(alignment: .top, spacing: 12) {
                                        Image(systemName: iconName(for: insight.kind))
                                            .foregroundStyle(insight.kind == .refillDue ? Theme.alert : Theme.accent)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(insight.title).font(.evergreenHeadline)
                                            Text(insight.detail).font(.footnote).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    if let recipient {
                        MedsTodaySection(recipient: recipient)
                    }

                    scribeCard

                    if !upcomingAppointments.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Coming up", systemImage: "calendar")
                            ForEach(upcomingAppointments) { entry in
                                Card {
                                    HStack(alignment: .top) {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(entry.title).font(.evergreenHeadline)
                                            Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                                                .font(.footnote).foregroundStyle(.secondary)
                                            if !entry.location.isEmpty {
                                                Text(entry.location).font(.footnote).foregroundStyle(.secondary)
                                            }
                                        }
                                        Spacer()
                                        Button {
                                            calendarDraft = CalendarEventDraft(
                                                title: entry.title,
                                                date: entry.date,
                                                location: entry.location,
                                                notes: entry.body
                                            )
                                        } label: {
                                            Image(systemName: "calendar.badge.plus")
                                                .foregroundStyle(Theme.accent)
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("Add \(entry.title) to Calendar")
                                    }
                                }
                            }
                        }
                    }

                    if !openTasks.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Open tasks", systemImage: "checklist")
                            ForEach(openTasks.prefix(4)) { task in
                                Button {
                                    navigation.openCircle(segment: .tasks)
                                } label: {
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
                                            Image(systemName: "chevron.right")
                                                .font(.footnote)
                                                .foregroundStyle(.tertiary)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                                .accessibilityHint("Opens Circle tasks")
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
                .padding(.bottom, 48)
            }
            .background(Theme.canvas)
            .navigationTitle(greeting)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .fullScreenCover(isPresented: $showingScribe) {
                VisitScribeView()
            }
            .sheet(item: $calendarDraft) { draft in
                CalendarEventComposer(draft: draft)
                    .ignoresSafeArea()
            }
        }
    }

    private var scribeCard: some View {
        Button {
            showingScribe = true
        } label: {
            Card(tint: Theme.accentSoft) {
                HStack(spacing: 12) {
                    Image(systemName: "waveform.badge.mic")
                        .font(.title2)
                        .foregroundStyle(Theme.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("At the doctor?").font(.evergreenHeadline)
                        Text("Record the visit and get a summary the whole family can read.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("visit-scribe")
    }

    private func iconName(for kind: CareInsight.Kind) -> String {
        switch kind {
        case .refillDue: "pills.circle.fill"
        case .missingInfo: "questionmark.circle.fill"
        case .appointmentPrep: "calendar.circle.fill"
        case .doseTracking: "clock.badge.exclamationmark"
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
        .environment(AppNavigation())
        .modelContainer(PreviewData.container)
}
