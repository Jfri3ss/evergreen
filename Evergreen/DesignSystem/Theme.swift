import SwiftUI

/// Design tokens. Warm, calm, competent — the opposite of a healthcare portal.
/// The primary buyer is 45–60: generous type, large touch targets, zero clutter.
enum Theme {
    // Deep evergreen primary; warm cream surfaces; coral strictly for medical alerts.
    static let accent = Color(red: 0.11, green: 0.37, blue: 0.28)
    static let accentSoft = Color(red: 0.11, green: 0.37, blue: 0.28).opacity(0.12)
    static let cream = Color(red: 0.98, green: 0.96, blue: 0.91)
    static let alert = Color(red: 0.85, green: 0.33, blue: 0.26)
    static let alertSoft = Color(red: 0.85, green: 0.33, blue: 0.26).opacity(0.12)

    static let cornerRadius: CGFloat = 16
    static let cardPadding: CGFloat = 16
}

extension Font {
    static let evergreenTitle = Font.system(.title2, design: .rounded, weight: .bold)
    static let evergreenHeadline = Font.system(.headline, design: .rounded)
    static let evergreenBody = Font.system(.body, design: .rounded)
}
