import SwiftUI
import SwiftData
import EvergreenCore

struct DocumentDetailView: View {
    let document: VaultDocument

    @Environment(\.modelContext) private var context
    @State private var showingText = false
    @State private var importMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !document.sortedPages.isEmpty {
                    TabView {
                        ForEach(document.sortedPages) { page in
                            if let image = UIImage(data: page.imageData) {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFit()
                                    .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
                                    .padding(.horizontal)
                            }
                        }
                    }
                    .tabViewStyle(.page)
                    .frame(height: 420)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        PillTag(text: document.category.rawValue)
                        Spacer()
                        Text(document.createdAt.formatted(date: .long, time: .omitted))
                            .font(.footnote).foregroundStyle(.secondary)
                    }

                    if !document.notes.isEmpty {
                        Text(document.notes).font(.evergreenBody)
                    }

                    if !document.ocrText.isEmpty {
                        DisclosureGroup("Recognized text", isExpanded: $showingText) {
                            Text(document.ocrText)
                                .font(.footnote.monospaced())
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }
                        .font(.evergreenHeadline)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .navigationTitle(document.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !document.ocrText.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    importMenu
                }
            }
        }
        .alert("Imported", isPresented: .init(
            get: { importMessage != nil },
            set: { if !$0 { importMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(importMessage ?? "")
        }
    }

    /// The vault pays off when a scan becomes structured data with one tap.
    private var importMenu: some View {
        Menu {
            if let med = MedicationLabelParser.parse(document.ocrText) {
                Button {
                    importMedication(med)
                } label: {
                    Label("Add \(med.name) to medications", systemImage: "pills")
                }
            }
            if let policy = InsuranceCardParser.parse(document.ocrText) {
                Button {
                    importInsurance(policy)
                } label: {
                    Label("Add \(policy.carrier.isEmpty ? "policy" : policy.carrier) to insurance", systemImage: "shield.lefthalf.filled")
                }
            }
        } label: {
            Label("Import", systemImage: "wand.and.stars")
        }
    }

    private func importMedication(_ parsed: ParsedMedication) {
        let med = Medication(name: parsed.name, dosage: parsed.dosage, schedule: parsed.schedule)
        med.prescribedBy = parsed.prescriber
        med.pharmacy = parsed.pharmacy
        med.recipient = document.recipient
        context.insert(med)
        importMessage = "\(parsed.name) \(parsed.dosage) added to medications. Review it on the Emergency tab."
    }

    private func importInsurance(_ parsed: ParsedInsurance) {
        let policy = InsurancePolicy(carrier: parsed.carrier, planName: parsed.planName, memberID: parsed.memberID)
        policy.groupNumber = parsed.groupNumber
        policy.recipient = document.recipient
        context.insert(policy)
        importMessage = "\(parsed.carrier.isEmpty ? "Policy" : parsed.carrier) added to insurance. Review it on the Emergency tab."
    }
}
