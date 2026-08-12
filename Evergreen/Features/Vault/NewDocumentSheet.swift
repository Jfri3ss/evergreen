import SwiftUI
import SwiftData

/// After scanning: name it, file it, and kick off OCR in the background.
struct NewDocumentSheet: View {
    let images: [UIImage]
    let recipient: CareRecipient?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var title = ""
    @State private var category: DocumentCategory = .medical
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(images.enumerated()), id: \.offset) { _, image in
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 72, height: 96)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                    .listRowBackground(Color.clear)
                }

                Section("Details") {
                    TextField("Title (e.g. Medicare card)", text: $title)
                    Picker("Category", selection: $category) {
                        ForEach(DocumentCategory.allCases) { Text($0.rawValue).tag($0) }
                    }
                    TextField("Notes (optional)", text: $notes, axis: .vertical)
                }
            }
            .navigationTitle("Save to Vault")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(title.isEmpty)
                }
            }
        }
    }

    private func save() {
        let document = VaultDocument(title: title, category: category)
        document.notes = notes
        document.recipient = recipient
        context.insert(document)

        for (index, image) in images.enumerated() {
            guard let data = image.jpegData(compressionQuality: 0.8) else { continue }
            let page = DocumentPage(pageIndex: index, imageData: data)
            page.document = document
            context.insert(page)
        }

        // OCR runs after save so the UI never waits on it.
        let capturedImages = images
        Task {
            let text = await OCRService.recognizeText(in: capturedImages)
            document.ocrText = text
        }
        dismiss()
    }
}
