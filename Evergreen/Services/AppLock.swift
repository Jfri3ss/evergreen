import Foundation
import LocalAuthentication
import Observation

/// Optional biometric lock (Face ID / Touch ID with passcode fallback).
/// Off by default: the buyer may share the phone with the parent, so forcing
/// a lock would hurt the wrong users. One toggle in Settings.
@MainActor
@Observable
final class AppLock {
    static let enabledKey = "appLockEnabled"

    var isLocked = false
    private var isAuthenticating = false

    private var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: Self.enabledKey)
    }

    func lockIfEnabled() {
        if isEnabled {
            isLocked = true
        }
    }

    func unlock() async {
        guard isLocked, !isAuthenticating else { return }
        isAuthenticating = true
        defer { isAuthenticating = false }

        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            // Device has no passcode: fail open rather than brick the app.
            isLocked = false
            return
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "Unlock your family's care information"
            )
            if success {
                isLocked = false
            }
        } catch {
            // User cancelled or auth failed: stay locked, they can retry.
        }
    }
}
