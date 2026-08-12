import SwiftUI

/// "What's mom's Medicare number?" — v1 answers via keyword retrieval over the OCR
/// corpus; the interface is built so an on-device LLM can slot in behind it (v1.1).
struct AskVaultView: View {
    let documents: [VaultDocument]

    @Environment(\.dismiss) private var dismiss
    @State private var question = ""
    @State private var answer: VaultAnswer?
    @State private var searched = false

    private let intelligence: VaultIntelligence = KeywordVaultIntelligence()

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TextField("e.g. What's the Medicare member ID?", text: $question, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(ask)

                Button("Ask", action: ask)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(question.trimmingCharacters(in: .whitespaces).isEmpty)

                if let answer {
                    Card(tint: Theme.accentSoft) {
                        VStack(alignment: .leading, spacing: 6) {
                            Label(answer.documentTitle, systemImage: "doc.text.magnifyingglass")
                                .font(.evergreenHeadline)
                            Text(answer.snippet)
                                .font(.evergreenBody)
                                .textSelection(.enabled)
                        }
                    }
                } else if searched {
                    Text("Nothing in the vault matches that yet. Scan the document it would be on, and ask again.")
                        .font(.evergreenBody)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Ask the Vault")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func ask() {
        answer = intelligence.answer(question: question, in: documents)
        searched = true
    }
}
