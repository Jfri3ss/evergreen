import Foundation

/// Hands the emergency snapshot to extension targets (widgets, future watch app)
/// through the shared app group. Write on app background; read in the widget.
public struct SnapshotStore {
    public static let defaultAppGroup = "group.com.example.evergreen"
    private static let key = "emergencySnapshot.v1"

    private let defaults: UserDefaults?

    public init(appGroup: String = SnapshotStore.defaultAppGroup) {
        self.defaults = UserDefaults(suiteName: appGroup)
    }

    public func save(_ snapshot: EmergencySnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults?.set(data, forKey: Self.key)
    }

    public func load() -> EmergencySnapshot? {
        guard let data = defaults?.data(forKey: Self.key) else { return nil }
        return try? JSONDecoder().decode(EmergencySnapshot.self, from: data)
    }

    public func clear() {
        defaults?.removeObject(forKey: Self.key)
    }
}
