import Foundation
import SwiftData

enum DocumentCategory: String, Codable, CaseIterable, Identifiable {
    case medical = "Medical"
    case insurance = "Insurance"
    case legal = "Legal"
    case financial = "Financial"
    case medication = "Medication"
    case other = "Other"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .medical: "stethoscope"
        case .insurance: "shield.lefthalf.filled"
        case .legal: "text.document"
        case .financial: "dollarsign.circle"
        case .medication: "pills"
        case .other: "folder"
        }
    }
}

/// A scanned document: one or more photographed pages plus on-device OCR text.
/// The OCR corpus is what makes the vault answerable ("what's mom's Medicare number?").
@Model
final class VaultDocument {
    var title: String = ""
    var categoryRaw: String = DocumentCategory.other.rawValue
    var ocrText: String = ""
    var notes: String = ""
    var createdAt: Date = Date.now
    var recipient: CareRecipient?

    @Relationship(deleteRule: .cascade, inverse: \DocumentPage.document)
    var pages: [DocumentPage]? = []

    init(title: String = "", category: DocumentCategory = .other) {
        self.title = title
        self.categoryRaw = category.rawValue
    }

    var category: DocumentCategory {
        get { DocumentCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var sortedPages: [DocumentPage] {
        (pages ?? []).sorted { $0.pageIndex < $1.pageIndex }
    }
}

@Model
final class DocumentPage {
    var pageIndex: Int = 0
    @Attribute(.externalStorage) var imageData: Data = Data()
    var document: VaultDocument?

    init(pageIndex: Int = 0, imageData: Data = Data()) {
        self.pageIndex = pageIndex
        self.imageData = imageData
    }
}
