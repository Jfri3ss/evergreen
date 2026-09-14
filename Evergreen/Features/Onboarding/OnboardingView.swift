import SwiftUI
import SwiftData
import UIKit

/// First run. The product promise: emergency-ready in ~15 minutes. Every step here
/// must earn its place — onboarding friction is the documented category killer.
struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Environment(\.modelContext) private var context

    private enum Step: Int, CaseIterable {
        case welcome, basics, medications, allergies
    }

    @State private var step: Step = .welcome

    // Collected locally; written to the store once at the end.
    @State private var parentName = ""
    @State private var relationshipLabel = ""
    @State private var hasBirthDate = false
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -75, to: .now) ?? .now
    @State private var bloodType = ""
    @State private var medications: [DraftMedication] = []
    @State private var allergies: [DraftAllergy] = []

    struct DraftMedication: Identifiable {
        let id = UUID()
        var name = ""
        var dosage = ""
        var schedule = ""
    }

    struct DraftAllergy: Identifiable {
        let id = UUID()
        var name = ""
        var severity: AllergySeverity = .severe
    }

    var body: some View {
        NavigationStack {
            VStack {
                switch step {
                case .welcome: welcome
                case .basics: basics
                case .medications: medicationStep
                case .allergies: allergyStep
                }
            }
            .padding()
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                if step != .welcome {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            step = Step(rawValue: step.rawValue - 1) ?? .welcome
                        } label: {
                            Label("Back", systemImage: "chevron.left")
                        }
                        .labelStyle(.titleAndIcon)
                        .buttonStyle(.plain)
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { hideKeyboard() }
                }
            }
        }
    }

    private var welcome: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "tree.fill")
                .font(.system(size: 64))
                .foregroundStyle(Theme.accent)
            Text("Evergreen")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
            Text("Everything about your parent's care, in one calm place. If there's ever an emergency, you'll be ready — starting in about 15 minutes.")
                .font(.evergreenBody)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
            Button {
                step = .basics
            } label: {
                Text("Get started")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }

    private var basics: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Who are you caring for?")
                .font(.evergreenTitle)
            Form {
                TextField("Their name", text: $parentName)
                    .textContentType(.name)
                    .submitLabel(.next)
                TextField("What you call them (e.g. Mom)", text: $relationshipLabel)
                    .submitLabel(.next)
                Toggle("Add date of birth", isOn: $hasBirthDate)
                if hasBirthDate {
                    DatePicker("Date of birth", selection: $birthDate, displayedComponents: .date)
                }
                TextField("Blood type, if known (e.g. O+)", text: $bloodType)
                    .submitLabel(.done)
            }
            .scrollContentBackground(.hidden)
            Button {
                step = .medications
            } label: {
                Text("Continue")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(parentName.isEmpty)
        }
    }

    private var medicationStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Current medications")
                .font(.evergreenTitle)
            Text("Grab the pill bottles if they're handy. You can add more anytime.")
                .font(.evergreenBody)
                .foregroundStyle(.secondary)

            List {
                ForEach($medications) { $med in
                    VStack(spacing: 6) {
                        TextField("Medication name", text: $med.name)
                        HStack {
                            TextField("Dosage", text: $med.dosage)
                            TextField("Schedule", text: $med.schedule)
                        }
                        .font(.footnote)
                    }
                }
                .onDelete { medications.remove(atOffsets: $0) }

                Button {
                    medications.append(DraftMedication())
                } label: {
                    Label("Add a medication", systemImage: "plus.circle.fill")
                }
            }
            .scrollContentBackground(.hidden)

            Button {
                step = .allergies
            } label: {
                Text(medications.isEmpty ? "Skip for now" : "Continue")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }

    private var allergyStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Allergies")
                .font(.evergreenTitle)
            Text("Especially medication allergies — the first thing an ER asks.")
                .font(.evergreenBody)
                .foregroundStyle(.secondary)

            List {
                ForEach($allergies) { $allergy in
                    HStack {
                        TextField("Allergy", text: $allergy.name)
                        Picker("Severity", selection: $allergy.severity) {
                            ForEach(AllergySeverity.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .labelsHidden()
                        .accessibilityLabel("Severity")
                    }
                }
                .onDelete { allergies.remove(atOffsets: $0) }

                Button {
                    allergies.append(DraftAllergy())
                } label: {
                    Label("Add an allergy", systemImage: "plus.circle.fill")
                }
            }
            .scrollContentBackground(.hidden)

            Button {
                finish()
            } label: {
                Text("Finish setup")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }

    private func finish() {
        let recipient = CareRecipient(name: parentName, relationshipLabel: relationshipLabel)
        if hasBirthDate { recipient.birthDate = birthDate }
        recipient.bloodType = bloodType
        context.insert(recipient)

        for draft in medications where !draft.name.isEmpty {
            let med = Medication(name: draft.name, dosage: draft.dosage, schedule: draft.schedule)
            med.recipient = recipient
        }
        for draft in allergies where !draft.name.isEmpty {
            let allergy = Allergy(name: draft.name, severity: draft.severity)
            allergy.recipient = recipient
        }

        let organizer = CircleMember(name: "You", role: .organizer)
        context.insert(organizer)

        hasCompletedOnboarding = true
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

#Preview {
    OnboardingView()
        .modelContainer(PreviewData.container)
}
