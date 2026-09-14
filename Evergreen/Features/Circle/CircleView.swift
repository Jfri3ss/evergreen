import SwiftUI
import SwiftData

/// The replacement for the sibling group text: one shared record of what's happening.
/// v1 is single-organizer (see ARCHITECTURE.md); members are a roster until CKShare.
struct CircleView: View {
    enum Segment: String, CaseIterable, Identifiable {
        case timeline = "Timeline"
        case tasks = "Tasks"
        case members = "Members"
        var id: String { rawValue }
    }

    @Environment(AppNavigation.self) private var navigation
    @State private var showingComposer = false
    @State private var showingNewTask = false
    @State private var showingNewMember = false

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Section", selection: $navigation.circleSegment) {
                    ForEach(Segment.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.bottom, 8)

                switch navigation.circleSegment {
                case .timeline:
                    TimelineListView(onCompose: { showingComposer = true })
                case .tasks:
                    TaskListView(onAdd: { showingNewTask = true })
                case .members:
                    MemberListView()
                }
            }
            .navigationTitle("Circle")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        switch navigation.circleSegment {
                        case .timeline: showingComposer = true
                        case .tasks: showingNewTask = true
                        case .members: showingNewMember = true
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add")
                }
            }
            .sheet(isPresented: $showingComposer) { TimelineComposerView() }
            .sheet(isPresented: $showingNewTask) { NewTaskView() }
            .sheet(isPresented: $showingNewMember) { NewMemberView() }
        }
    }
}

struct TimelineListView: View {
    var onCompose: () -> Void = {}
    @Query(sort: \TimelineEntry.date, order: .reverse) private var entries: [TimelineEntry]
    @Environment(\.modelContext) private var context
    @State private var calendarDraft: CalendarEventDraft?

    var body: some View {
        if entries.isEmpty {
            EmptyStateView(
                systemImage: "text.bubble",
                title: "No updates yet",
                message: "Post updates, appointments, and medication changes so everyone stays on the same page.",
                actionTitle: "Post an update",
                action: onCompose
            )
            Spacer()
        } else {
            List {
                ForEach(entries) { entry in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: entry.kind.systemImage)
                            .foregroundStyle(Theme.accent)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.title).font(.evergreenBody.weight(.semibold))
                            if !entry.body.isEmpty {
                                Text(entry.body).font(.evergreenBody).foregroundStyle(.secondary)
                            }
                            HStack(spacing: 6) {
                                if entry.kind == .appointment {
                                    PillTag(text: entry.date.formatted(date: .abbreviated, time: .shortened))
                                    if !entry.location.isEmpty {
                                        Text(entry.location).font(.caption).foregroundStyle(.secondary)
                                    }
                                } else {
                                    Text("\(entry.authorName.isEmpty ? "Someone" : entry.authorName) · \(entry.date.formatted(.relative(presentation: .named)))")
                                        .font(.caption).foregroundStyle(.tertiary)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 2)
                    .contextMenu {
                        if entry.kind == .appointment && entry.date > .now {
                            Button {
                                calendarDraft = CalendarEventDraft(
                                    title: entry.title,
                                    date: entry.date,
                                    location: entry.location,
                                    notes: entry.body
                                )
                            } label: {
                                Label("Add to Calendar", systemImage: "calendar.badge.plus")
                            }
                        }
                    }
                }
                .onDelete { offsets in
                    for index in offsets { context.delete(entries[index]) }
                }
            }
            .listStyle(.plain)
            .sheet(item: $calendarDraft) { draft in
                CalendarEventComposer(draft: draft)
                    .ignoresSafeArea()
            }
        }
    }
}

struct TaskListView: View {
    var onAdd: () -> Void = {}
    @Query(sort: \CareTask.createdAt, order: .reverse) private var tasks: [CareTask]
    @Environment(\.modelContext) private var context

    var body: some View {
        if tasks.isEmpty {
            EmptyStateView(
                systemImage: "checklist",
                title: "No tasks",
                message: "Add tasks and hand them off — refills, rides, calls. Shared work is lighter work.",
                actionTitle: "Add a task",
                action: onAdd
            )
            Spacer()
        } else {
            List {
                ForEach(tasks) { task in
                    HStack {
                        Button {
                            task.isDone.toggle()
                        } label: {
                            Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(task.isDone ? Theme.accent : .secondary)
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.title)
                                .font(.evergreenBody)
                                .strikethrough(task.isDone)
                                .foregroundStyle(task.isDone ? .secondary : .primary)
                            HStack(spacing: 6) {
                                if !task.assigneeName.isEmpty {
                                    Text(task.assigneeName).font(.caption).foregroundStyle(.secondary)
                                }
                                if let due = task.dueDate {
                                    Text("Due \(due.formatted(.dateTime.month(.abbreviated).day()))")
                                        .font(.caption)
                                        .foregroundStyle(due < .now && !task.isDone ? Theme.alert : .secondary)
                                }
                            }
                        }
                    }
                }
                .onDelete { offsets in
                    for index in offsets { context.delete(tasks[index]) }
                }
            }
            .listStyle(.plain)
        }
    }
}

struct MemberListView: View {
    @Query(sort: \CircleMember.createdAt) private var members: [CircleMember]
    @Environment(\.modelContext) private var context

    var body: some View {
        List {
            ForEach(members) { member in
                HStack {
                    Circle()
                        .fill(Theme.accentSoft)
                        .frame(width: 36, height: 36)
                        .overlay {
                            Text(member.name.prefix(1))
                                .font(.evergreenHeadline)
                                .foregroundStyle(Theme.accent)
                        }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(member.name).font(.evergreenBody.weight(.semibold))
                        Text(member.role.rawValue).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            .onDelete { offsets in
                for index in offsets { context.delete(members[index]) }
            }

            Section {
                Text("Live shared access for family members arrives in a future update. For now, share the emergency PDF and post updates here as the family's single source of truth.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .listStyle(.insetGrouped)
    }
}

#Preview {
    CircleView()
        .environment(AppNavigation())
        .modelContainer(PreviewData.container)
}
