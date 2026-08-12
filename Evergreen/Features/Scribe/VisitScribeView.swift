import SwiftUI
import SwiftData
import EvergreenCore

/// The visit scribe: consent → record → review. The summary posts to the circle
/// timeline and the full transcript is saved to the vault (searchable, askable).
/// Consent is a first-class step, not fine print — see docs/SECURITY.md.
struct VisitScribeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var recipients: [CareRecipient]

    @State private var recorder = VisitRecorder()
    @State private var step: Step = .consent
    @State private var summary = VisitSummary()
    @State private var visitTitle = ""

    private enum Step {
        case consent, recording, review
    }

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case .consent: consentStep
                case .recording: recordingStep
                case .review: reviewStep
                }
            }
            .navigationTitle("Record a Visit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        recorder.reset()
                        dismiss()
                    }
                }
            }
        }
        .interactiveDismissDisabled(step == .recording)
    }

    private var consentStep: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "waveform.badge.mic")
                .font(.system(size: 52))
                .foregroundStyle(Theme.accent)
            Text("Before you record")
                .font(.evergreenTitle)
            VStack(alignment: .leading, spacing: 12) {
                Label("Ask the doctor if it's OK to record. Most say yes — it helps you follow their instructions.", systemImage: "person.wave.2")
                Label("Some states require everyone in the room to agree. Announcing it covers you.", systemImage: "checkmark.shield")
                Label("Transcription happens on this phone when possible. The audio isn't stored.", systemImage: "iphone.gen3")
            }
            .font(.evergreenBody)
            .padding(.horizontal)
            Spacer()
            Button {
                step = .recording
                Task { await recorder.start() }
            } label: {
                Text("Everyone knows we're recording — start")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal)
        }
        .padding(.vertical)
    }

    private var recordingStep: some View {
        VStack(spacing: 16) {
            switch recorder.state {
            case .denied:
                EmptyStateView(
                    systemImage: "mic.slash",
                    title: "Microphone access needed",
                    message: "Allow microphone and speech recognition in Settings to record visits."
                )
            case .failed(let message):
                EmptyStateView(systemImage: "exclamationmark.triangle", title: "Couldn't record", message: message)
            default:
                HStack(spacing: 8) {
                    Circle()
                        .fill(Theme.alert)
                        .frame(width: 10, height: 10)
                    Text("Recording")
                        .font(.evergreenHeadline)
                }
                .padding(.top)

                ScrollView {
                    Text(recorder.transcript.isEmpty ? "Listening…" : recorder.transcript)
                        .font(.evergreenBody)
                        .foregroundStyle(recorder.transcript.isEmpty ? .secondary : .primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                .padding(.horizontal)

                Button {
                    recorder.stop()
                    summary = VisitTranscriptParser.summarize(recorder.transcript)
                    visitTitle = "Doctor visit — \(Date.now.formatted(date: .abbreviated, time: .omitted))"
                    step = .review
                } label: {
                    Label("Stop & summarize", systemImage: "stop.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(Theme.alert)
                .padding([.horizontal, .bottom])
            }
        }
    }

    private var reviewStep: some View {
        Form {
            Section("Title") {
                TextField("Visit title", text: $visitTitle)
            }

            if !summary.medicationChanges.isEmpty {
                Section("Medication changes") {
                    ForEach(summary.medicationChanges, id: \.self) { Text($0) }
                }
            }
            if !summary.actionItems.isEmpty {
                Section("To do") {
                    ForEach(summary.actionItems, id: \.self) { Text($0) }
                }
            }
            if !summary.keyPoints.isEmpty {
                Section("Key points") {
                    ForEach(summary.keyPoints, id: \.self) { Text($0) }
                }
            }
            if summary.isEmpty {
                Section {
                    Text("We couldn't pick out specifics, but the full transcript will be saved to the vault.")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Full transcript") {
                Text(recorder.transcript.isEmpty ? "—" : recorder.transcript)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Button {
                save()
            } label: {
                Text("Save to timeline & vault")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(visitTitle.isEmpty)
        }
    }

    private func save() {
        let recipient = recipients.first

        let entry = TimelineEntry(
            kind: .visitSummary,
            title: visitTitle,
            body: summary.isEmpty ? String(recorder.transcript.prefix(400)) : summary.formattedText,
            date: .now
        )
        entry.authorName = "You"
        entry.recipient = recipient
        context.insert(entry)

        if !recorder.transcript.isEmpty {
            let document = VaultDocument(title: visitTitle, category: .medical)
            document.ocrText = recorder.transcript
            document.notes = "Visit transcript (recorded with consent)."
            document.recipient = recipient
            context.insert(document)
        }

        recorder.reset()
        dismiss()
    }
}
