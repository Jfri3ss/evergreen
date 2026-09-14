import SwiftUI

/// Shown once, right after onboarding — when the user has just built the emergency
/// profile and the value is most tangible. Soft gate in this build ("Not now" allowed);
/// trial/hard-gate design is an open question in docs/ROADMAP.md.
struct PaywallView: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "tree.fill")
                .font(.system(size: 56))
                .foregroundStyle(Theme.accent)

            Text("The Evergreen Family Plan")
                .font(.system(.title, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: 16) {
                benefit(icon: "cross.case.fill",
                        title: "Always emergency-ready",
                        detail: "Every med, allergy, and card — on your phone and shareable in seconds.")
                benefit(icon: "archivebox.fill",
                        title: "The whole paper trail, searchable",
                        detail: "Scan anything once. Find it instantly, forever.")
                benefit(icon: "person.3.fill",
                        title: "One plan covers the family",
                        detail: "One payment. Everyone helping stays on the same page.")
            }
            .padding(.horizontal)

            Spacer()

            VStack(spacing: 12) {
                if let product = subscriptions.familyPlan {
                    Button {
                        Task { await subscriptions.purchase(product) }
                    } label: {
                        Text("Start Family Plan — \(product.displayPrice)/year")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                } else {
                    Text("Pricing appears once the Family Plan is set up in App Store Connect.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Button("Not now") { dismiss() }
                    .font(.evergreenBody)
                    .foregroundStyle(.secondary)

                Button("Restore purchases") {
                    Task { await subscriptions.restore() }
                }
                .font(.footnote)
                .foregroundStyle(.tertiary)
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 32)
        .task {
            await subscriptions.loadProducts()
        }
        .onChange(of: subscriptions.isSubscribed) { _, subscribed in
            if subscribed { dismiss() }
        }
    }

    private func benefit(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.evergreenHeadline)
                Text(detail).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    PaywallView()
        .environment(SubscriptionManager())
}
