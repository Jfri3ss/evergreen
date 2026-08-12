import SwiftUI
import UIKit

/// UIActivityViewController wrapper for sharing exports. Cleans up sensitive
/// temp artifacts (e.g. the emergency PDF) once the share sheet closes.
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]
    var onDismiss: (() -> Void)? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in
            onDismiss?()
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
