import Foundation
import WidgetKit
import EvergreenCore

/// Publishes the emergency snapshot to the shared app group so the widget
/// (and future watch app) can render it without touching the database.
enum WidgetBridge {
    @MainActor
    static func publish(_ recipient: CareRecipient?) {
        let store = SnapshotStore()
        if let recipient {
            store.save(recipient.emergencySnapshot())
        } else {
            store.clear()
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
}
