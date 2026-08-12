import WidgetKit
import SwiftUI
import EvergreenCore

@main
struct EvergreenWidgetsBundle: WidgetBundle {
    var body: some Widget {
        EmergencyProfileWidget()
    }
}

struct EmergencyEntry: TimelineEntry {
    let date: Date
    let snapshot: EmergencySnapshot?
}

struct EmergencyProvider: TimelineProvider {
    func placeholder(in context: Context) -> EmergencyEntry {
        EmergencyEntry(date: .now, snapshot: .previewPlaceholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (EmergencyEntry) -> Void) {
        completion(EmergencyEntry(date: .now, snapshot: SnapshotStore().load() ?? .previewPlaceholder))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EmergencyEntry>) -> Void) {
        let entry = EmergencyEntry(date: .now, snapshot: SnapshotStore().load())
        // Data changes only when the app publishes; the app triggers reloads.
        completion(Timeline(entries: [entry], policy: .never))
    }
}

/// One job: the emergency profile, one tap away — from the Lock Screen,
/// in the hallway outside the ER.
struct EmergencyProfileWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "EmergencyProfile", provider: EmergencyProvider()) { entry in
            EmergencyWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "evergreen://emergency"))
        }
        .configurationDisplayName("Emergency Profile")
        .description("Your loved one's emergency information, one tap away.")
        .supportedFamilies([.systemSmall, .accessoryRectangular, .accessoryCircular])
    }
}

struct EmergencyWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: EmergencyEntry

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "cross.case.fill")
                    .font(.title3)
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Label(entry.snapshot?.name ?? "Set up profile", systemImage: "cross.case.fill")
                    .font(.headline)
                if let snapshot = entry.snapshot {
                    Text(statusLine(for: snapshot))
                        .font(.caption)
                }
            }
        default:
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "cross.case.fill")
                    .font(.title2)
                    .foregroundStyle(.red)
                Text(entry.snapshot?.name ?? "Set up the emergency profile")
                    .font(.headline)
                    .lineLimit(2)
                if let snapshot = entry.snapshot {
                    Text(statusLine(for: snapshot))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("Open emergency profile")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func statusLine(for snapshot: EmergencySnapshot) -> String {
        var parts: [String] = []
        if !snapshot.medications.isEmpty { parts.append("\(snapshot.medications.count) meds") }
        if !snapshot.allergies.isEmpty { parts.append("\(snapshot.allergies.count) allergies") }
        return parts.isEmpty ? "Profile ready" : parts.joined(separator: " · ")
    }
}

extension EmergencySnapshot {
    /// Redacted-style sample for widget gallery previews only.
    static let previewPlaceholder = EmergencySnapshot(
        name: "Mom",
        identityLine: "Age 78 · Blood type O+",
        allergies: ["Penicillin (Severe)"],
        medications: ["Metoprolol 50 mg", "Metformin 500 mg"]
    )
}
