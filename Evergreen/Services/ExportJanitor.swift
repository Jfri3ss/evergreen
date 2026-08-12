import Foundation

/// Exported emergency PDFs are written to the temp directory for the share sheet.
/// They contain the most sensitive data in the app, so they are removed after
/// sharing and swept at every launch as a backstop.
enum ExportJanitor {
    static func sweep() {
        let fileManager = FileManager.default
        guard let files = try? fileManager.contentsOfDirectory(
            at: fileManager.temporaryDirectory,
            includingPropertiesForKeys: nil
        ) else { return }

        for url in files where url.pathExtension.lowercased() == "pdf" {
            try? fileManager.removeItem(at: url)
        }
    }
}
