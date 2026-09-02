# Agent entry

Standing SwiftUI rule (this has shipped in every app in this portfolio):

`.buttonStyle(.plain)` and `onTapGesture` hit glyphs only. Put `.contentShape(Rectangle())` on the **control**, immediately before the style or gesture. Hit area ≥ 44pt. Prefer `Button` / `NavigationLink` in a `List` over overlay gestures.

Full rule: `.cursor/rules/swiftui-tap-targets.mdc` (`alwaysApply: true`). Copy that file into any new SwiftUI repo on day one.
