import SwiftUI
import SwiftData

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("hasSeenPaywall") private var hasSeenPaywall = false
    @State private var showingPaywall = false

    @Environment(AppLock.self) private var appLock
    @Environment(\.scenePhase) private var scenePhase
    @Query private var recipients: [CareRecipient]

    var body: some View {
        ZStack {
            if hasCompletedOnboarding {
                MainTabView()
                    .onAppear {
                        if !hasSeenPaywall {
                            showingPaywall = true
                            hasSeenPaywall = true
                        }
                    }
                    .sheet(isPresented: $showingPaywall) {
                        PaywallView()
                    }
            } else {
                OnboardingView()
            }

            // Redact the app-switcher snapshot while auth UI is not up.
            if scenePhase != .active, hasCompletedOnboarding, !appLock.isLocked {
                PrivacyShieldView()
                    .transition(.opacity)
            }

            if appLock.isLocked {
                LockScreenView {
                    await appLock.unlock()
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                appLock.lockIfEnabled()
                WidgetBridge.publish(recipients.first)
                // Re-plan reminders against whatever changed this session.
                let recipient = recipients.first
                Task { await NotificationScheduler.refreshIfEnabled(for: recipient) }
            case .active:
                if appLock.isLocked {
                    Task { await appLock.unlock() }
                }
            default:
                break
            }
        }
    }
}

enum AppTab: Hashable {
    case today, emergency, vault, circle
}

struct MainTabView: View {
    @State private var selection: AppTab = .today

    var body: some View {
        TabView(selection: $selection) {
            Tab("Today", systemImage: "sun.horizon.fill", value: .today) {
                TodayView()
            }
            Tab("Emergency", systemImage: "cross.case.fill", value: .emergency) {
                EmergencyProfileView()
            }
            Tab("Vault", systemImage: "archivebox.fill", value: .vault) {
                VaultView()
            }
            Tab("Circle", systemImage: "person.3.fill", value: .circle) {
                CircleView()
            }
        }
        .onOpenURL { url in
            // evergreen://emergency — the widget's one job: get here in one tap.
            if url.host() == "emergency" {
                selection = .emergency
            }
        }
    }
}

#Preview {
    RootView()
        .environment(SubscriptionManager())
        .environment(AppLock())
        .modelContainer(PreviewData.container)
}
