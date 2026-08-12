import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SubscriptionManager.self) private var subscriptions
    @AppStorage(AppLock.enabledKey) private var appLockEnabled = false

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
                        Text("Subscription products load from App Store Connect once configured.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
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
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                await subscriptions.loadProducts()
            }
        }
    }
}
