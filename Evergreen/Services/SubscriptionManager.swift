import Foundation
import StoreKit

/// StoreKit 2 family-plan subscription. Product must be created in App Store Connect
/// with a matching identifier. Pricing thesis: one annual payment covers the whole
/// circle, priced well under measured willingness to pay (see docs/PRODUCT.md).
@MainActor
@Observable
final class SubscriptionManager {
    static let familyPlanID = "com.example.evergreen.familyplan.annual"

    private(set) var familyPlan: Product?
    private(set) var isSubscribed = false

    // nonisolated so deinit can cancel; only touched from init/deinit.
    nonisolated(unsafe) private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    await self?.refreshEntitlements()
                }
            }
        }
        Task { await refreshEntitlements() }
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProducts() async {
        do {
            let products = try await Product.products(for: [Self.familyPlanID])
            familyPlan = products.first
        } catch {
            // Products unavailable (not configured yet, or offline). UI degrades gracefully.
        }
    }

    func purchase(_ product: Product) async {
        do {
            let result = try await product.purchase()
            if case .success(.verified(let transaction)) = result {
                await transaction.finish()
                await refreshEntitlements()
            }
        } catch {
            // Purchase cancelled or failed; nothing to clean up.
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlements()
    }

    private func refreshEntitlements() async {
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               transaction.productID == Self.familyPlanID {
                isSubscribed = true
                return
            }
        }
        isSubscribed = false
    }
}
