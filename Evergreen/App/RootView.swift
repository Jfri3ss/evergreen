import SwiftUI
import SwiftData

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("hasSeenPaywall") private var hasSeenPaywall = false
    @State private var showingPaywall = false

    var body: some View {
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
        .modelContainer(PreviewData.container)
}
