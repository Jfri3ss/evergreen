import SwiftUI
import SwiftData
import EvergreenCore

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SubscriptionManager.self) private var subscriptions
    @AppStorage(AppLock.enabledKey) private var appLockEnabled = false
    @AppStorage(NotificationScheduler.enabledKey) private var remindersEnabled = false
    @AppStorage(NotificationScheduler.slotMinutesKey(.morning)) private var morningMinutes = 8 * 60
    @AppStorage(NotificationScheduler.slotMinutesKey(.midday)) private var middayMinutes = 12 * 60 + 30
    @AppStorage(NotificationScheduler.slotMinutesKey(.evening)) private var eveningMinutes = 18 * 60
    @AppStorage(NotificationScheduler.slotMinutesKey(.bedtime)) private var bedtimeMinutes = 21 * 60 + 30
    @Query private var recipients: [CareRecipient]
    @State private var showingPaywall = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle(isOn: $appLockEnabled) {
                        Label("Require Face ID", systemImage: "faceid")
                    }
                } header: {
                    Text("Security")
                } footer: {
                    Text("Locks Evergreen when you leave the app. Uses Face ID, Touch ID, or your passcode.")
                }

                Section {
                    Toggle(isOn: $remindersEnabled) {
                        Label("Med & refill reminders", systemImage: "bell.badge")
                    }
                    if remindersEnabled {
                        SlotTimeRow(slot: .morning, minutes: $morningMinutes)
                        SlotTimeRow(slot: .midday, minutes: $middayMinutes)
                        SlotTimeRow(slot: .evening, minutes: $eveningMinutes)
                        SlotTimeRow(slot: .bedtime, minutes: $bedtimeMinutes)
                    }
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("Dose reminders at these times, refill alerts a week out and on the due day, and a heads-up the evening before appointments. All local to this device.")
                }

                Section("Evergreen Family Plan") {
                    if subscriptions.isSubscribed {
                        Label("Active — thank you", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Theme.accent)
                    } else if let product = subscriptions.familyPlan {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("One payment covers your whole family circle.")
                                .font(.evergreenBody)
                            Button("Subscribe — \(product.displayPrice)/year") {
                                Task { await subscriptions.purchase(product) }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    } else {
                        Text("Pricing appears once the Family Plan is set up in App Store Connect.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Button("See Family Plan") {
                            showingPaywall = true
                        }
                    }

                    Button("Restore purchases") {
                        Task { await subscriptions.restore() }
                    }
                }

                Section("Privacy") {
                    Text("Your family's information stays on this device and in your private iCloud. Document text recognition runs entirely on-device. We will never sell data. Ever.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("About") {
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            // On the List, not the Section: modifiers wrapping a Section can
            // break List's special-case section handling.
            .onChange(of: remindersEnabled) { _, enabled in
                if enabled {
                    Task {
                        if await NotificationScheduler.enable(for: recipients.first) == false {
                            remindersEnabled = false  // permission declined
                        }
                    }
                } else {
                    NotificationScheduler.disable()
                }
            }
            .onChange(of: morningMinutes) { rescheduleReminders() }
            .onChange(of: middayMinutes) { rescheduleReminders() }
            .onChange(of: eveningMinutes) { rescheduleReminders() }
            .onChange(of: bedtimeMinutes) { rescheduleReminders() }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallView()
            }
            .task {
                await subscriptions.loadProducts()
            }
        }
    }

    private func rescheduleReminders() {
        Task { await NotificationScheduler.refreshIfEnabled(for: recipients.first) }
    }
}

/// One dose slot's reminder time, stored as minutes after midnight.
private struct SlotTimeRow: View {
    let slot: DoseSlot
    @Binding var minutes: Int

    var body: some View {
        DatePicker(selection: timeBinding, displayedComponents: .hourAndMinute) {
            Label(slot.displayName, systemImage: slot.systemImage)
        }
    }

    private var timeBinding: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let components = Calendar.current.dateComponents([.hour, .minute], from: date)
            minutes = (components.hour ?? 8) * 60 + (components.minute ?? 0)
        }
    }
}
