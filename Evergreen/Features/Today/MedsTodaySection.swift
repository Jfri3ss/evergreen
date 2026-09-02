import SwiftUI
import SwiftData
import EvergreenCore

/// The daily med checklist on Today: active medications fanned out into
/// morning/midday/evening/bedtime groups, each dose a one-tap check-off.
/// Slot logic lives in EvergreenCore (MedicationScheduleParser, DoseChecklist).
struct MedsTodaySection: View {
    let recipient: CareRecipient

    @Environment(\.modelContext) private var context
    @AppStorage(NotificationScheduler.enabledKey) private var remindersEnabled = false
    @AppStorage(NotificationScheduler.promptDismissedKey) private var reminderPromptDismissed = false

    private var activeMeds: [Medication] {
        (recipient.medications ?? []).filter(\.isActive)
    }

    private var checklist: DoseChecklist {
        DoseChecklist.build(medications: activeMeds.map { med in
            DoseChecklist.MedicationInput(
                id: med.uuid.uuidString,
                name: med.name,
                dosage: med.dosage,
                schedule: med.schedule,
                takenSlots: med.takenSlots()
            )
        })
    }

    var body: some View {
        let checklist = self.checklist
        if !checklist.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(
                    title: checklist.totalCount > 0 && checklist.takenCount == checklist.totalCount
                        ? "Today's meds — all done"
                        : "Today's meds",
                    systemImage: "pills"
                )

                ForEach(checklist.groups) { group in
                    Card(tint: group.isComplete ? Theme.accentSoft : Color(.secondarySystemGroupedBackground)) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Label(group.slot.displayName, systemImage: group.slot.systemImage)
                                    .font(.evergreenHeadline)
                                Spacer()
                                Text("\(group.takenCount) of \(group.items.count)")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            ForEach(group.items) { item in
                                doseRow(item)
                            }
                        }
                    }
                }

                if !checklist.asNeededNames.isEmpty {
                    Text("As needed: \(checklist.asNeededNames.joined(separator: ", "))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                }

                // Offer reminders in context — once, after the checklist exists.
                if !remindersEnabled && !reminderPromptDismissed && !checklist.groups.isEmpty {
                    reminderPrompt
                }
            }
        }
    }

    private var reminderPrompt: some View {
        Card(tint: Theme.accentSoft) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Reminders at med times?", systemImage: "bell.badge")
                    .font(.evergreenHeadline)
                Text("A quiet nudge at each dose time, plus refill alerts. All on this device.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                HStack {
                    Button("Enable") {
                        Task {
                            _ = await NotificationScheduler.enable(for: recipient)
                            reminderPromptDismissed = true
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    Button("Not now") {
                        reminderPromptDismissed = true
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    private func doseRow(_ item: DoseChecklist.Item) -> some View {
        Button {
            toggle(item)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: item.isTaken ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.isTaken ? Theme.accent : Color.secondary)
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.name)
                        .font(.evergreenBody)
                        .strikethrough(item.isTaken, color: .secondary)
                        .foregroundStyle(item.isTaken ? Color.secondary : Color.primary)
                    if !item.dosage.isEmpty {
                        Text(item.dosage)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .contentShape(Rectangle())
        .buttonStyle(.plain)
        .accessibilityLabel("\(item.name), \(item.slot.displayName) dose, \(item.isTaken ? "taken" : "not taken")")
    }

    private func toggle(_ item: DoseChecklist.Item) {
        guard let med = activeMeds.first(where: { $0.uuid.uuidString == item.medicationID }) else { return }
        if item.isTaken {
            for entry in (med.doseLog ?? [])
            where entry.slot == item.slot && Calendar.current.isDate(entry.day, inSameDayAs: .now) {
                context.delete(entry)
            }
        } else {
            let entry = DoseLogEntry(slot: item.slot)
            entry.medication = med
            context.insert(entry)
        }
    }
}

#Preview {
    ScrollView {
        MedsTodayPreviewHost()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .modelContainer(PreviewData.container)
}

private struct MedsTodayPreviewHost: View {
    @Query private var recipients: [CareRecipient]

    var body: some View {
        if let recipient = recipients.first {
            MedsTodaySection(recipient: recipient)
        }
    }
}
