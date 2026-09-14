import SwiftUI

/// Shown over the UI whenever the app is not active, so the iOS app-switcher
/// snapshot never reveals medications, documents, or family updates.
struct PrivacyShieldView: View {
    var body: some View {
        ZStack {
            Theme.canvas.ignoresSafeArea()
            Image(systemName: "tree.fill")
                .font(.system(size: 56))
                .foregroundStyle(Theme.accent)
        }
    }
}

struct LockScreenView: View {
    let unlock: () async -> Void

    var body: some View {
        ZStack {
            Theme.canvas.ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(Theme.accent)
                Text("Evergreen is locked")
                    .font(.evergreenTitle)
                Button {
                    Task { await unlock() }
                } label: {
                    Label("Unlock", systemImage: "faceid")
                        .padding(.horizontal, 8)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
    }
}
