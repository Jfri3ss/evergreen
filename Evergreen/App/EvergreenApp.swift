import SwiftUI
import SwiftData

@main
struct EvergreenApp: App {
    let container: ModelContainer = {
        let schema = Schema([
            CareRecipient.self,
            Medication.self,
            DoseLogEntry.self,
            Allergy.self,
            Condition.self,
            CareContact.self,
            InsurancePolicy.self,
            VaultDocument.self,
            DocumentPage.self,
            TimelineEntry.self,
            CareTask.self,
            CircleMember.self,
        ])
        // v1: local store. Flip `cloudKitDatabase` to `.automatic` once the iCloud
        // container is configured in the developer portal (see ARCHITECTURE.md).
        let config = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    @State private var subscriptions = SubscriptionManager()
    @State private var appLock = AppLock()
    @State private var navigation = AppNavigation()

    init() {
        // Backstop: clear any exported PDFs that survived a previous session.
        ExportJanitor.sweep()
        PreviewData.applyLaunchFlagsIfRequested()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(subscriptions)
                .environment(appLock)
                .environment(navigation)
                .tint(Theme.accent)
                .background(Theme.canvas)
        }
        .modelContainer(container)
    }
}
