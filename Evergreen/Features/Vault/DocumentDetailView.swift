import SwiftUI
import SwiftData

struct DocumentDetailView: View {
    let document: VaultDocument

    @State private var showingText = false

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
    }
}
