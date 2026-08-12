import SwiftUI
import SwiftData

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("hasSeenPaywall") private var hasSeenPaywall = false
    @State private var showingPaywall = false

    @Environment(AppLock.self) private var appLock
    @Environment(\.scenePhase) private var scenePhase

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

struct MainTabView: View {
    var body: some View {
        TabView {
            Tab("Today", systemImage: "sun.horizon.fill") {
                TodayView()
            }
            Tab("Emergency", systemImage: "cross.case.fill") {
                EmergencyProfileView()
            }
            Tab("Vault", systemImage: "archivebox.fill") {
                VaultView()
            }
            Tab("Circle", systemImage: "person.3.fill") {
                CircleView()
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
