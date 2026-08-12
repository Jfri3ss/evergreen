import SwiftUI
import SwiftData

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some View {
        if hasCompletedOnboarding {
            MainTabView()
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
