import SwiftUI
import SwiftData

/// The family vault: photograph anything, OCR makes it answerable. Data gravity = moat.
struct VaultView: View {
    @Query(sort: \VaultDocument.createdAt, order: .reverse) private var documents: [VaultDocument]
    @Query private var recipients: [CareRecipient]
    @Environment(\.modelContext) private var context

    @State private var searchText = ""
    @State private var selectedCategory: DocumentCategory?
    @State private var showingScanner = false
    @State private var scannedImages: [UIImage] = []
    @State private var showingNewDocument = false
    @State private var showingAsk = false

    private var filtered: [VaultDocument] {
        documents.filter { doc in
            let categoryMatch = selectedCategory == nil || doc.category == selectedCategory
            let searchMatch = searchText.isEmpty
                || doc.title.localizedCaseInsensitiveContains(searchText)
                || doc.ocrText.localizedCaseInsensitiveContains(searchText)
            return categoryMatch && searchMatch
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if documents.isEmpty {
                    EmptyStateView(
                        systemImage: "archivebox",
                        title: "The vault is empty",
                        message: "Scan insurance cards, pill bottles, discharge papers — anything you might need to find again fast.",
                        actionTitle: "Scan a document"
                    ) {
                        showingScanner = true
                    }
                } else {
                    documentList
                }
            }
            .navigationTitle("Vault")
            .searchable(text: $searchText, prompt: "Search everything in the vault")
            .toolbar {
                ToolbarItem(placement: .secondaryAction) {
                    Button {
                        showingAsk = true
                    } label: {
                        Label("Ask the vault", systemImage: "questionmark.bubble")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingScanner = true
                    } label: {
                        Label("Scan", systemImage: "doc.viewfinder")
                    }
                }
            }
            .fullScreenCover(isPresented: $showingScanner, onDismiss: {
                // Present the save sheet only after the camera is fully gone,
                // otherwise iOS drops the presentation.
                showingNewDocument = !scannedImages.isEmpty
            }) {
                DocumentScannerView { images in
                    scannedImages = images
                }
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showingNewDocument) {
                NewDocumentSheet(images: scannedImages, recipient: recipients.first)
            }
            .sheet(isPresented: $showingAsk) {
                AskVaultView(documents: documents)
            }
        }
    }

    private var documentList: some View {
        List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        categoryChip(nil, label: "All")
                        ForEach(DocumentCategory.allCases) { category in
                            categoryChip(category, label: category.rawValue)
                        }
                    }
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(filtered) { doc in
                    NavigationLink(value: doc.persistentModelID) {
                        HStack(spacing: 12) {
                            Image(systemName: doc.category.systemImage)
                                .font(.title3)
                                .foregroundStyle(Theme.accent)
                                .frame(width: 32)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(doc.title).font(.evergreenBody.weight(.semibold))
                                Text("\(doc.category.rawValue) · \(doc.createdAt.formatted(date: .abbreviated, time: .omitted))")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .onDelete { offsets in
                    for index in offsets {
                        context.delete(filtered[index])
                    }
                }
            }
        }
        .navigationDestination(for: PersistentIdentifier.self) { id in
            if let doc: VaultDocument = context.registeredModel(for: id) {
                DocumentDetailView(document: doc)
            }
        }
    }

    private func categoryChip(_ category: DocumentCategory?, label: String) -> some View {
        Button {
            selectedCategory = category
        } label: {
            Text(label)
                .font(.footnote.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    selectedCategory == category ? Theme.accent : Color(.tertiarySystemFill),
                    in: Capsule()
                )
                .foregroundStyle(selectedCategory == category ? .white : .primary)
        }
        .contentShape(Rectangle())
        .buttonStyle(.plain)
    }
}

#Preview {
    VaultView()
        .modelContainer(PreviewData.container)
}
