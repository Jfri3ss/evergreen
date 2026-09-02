---
name: swiftui-tap-targets
description: Prevent SwiftUI tap-target misses when building or editing iOS SwiftUI apps. Use when creating a new SwiftUI app, scaffolding iOS UI, or adding Button, NavigationLink, onTapGesture, buttonStyle(.plain), list rows, cards, chips, quiz choices, or filters.
---

# SwiftUI tap targets

`.buttonStyle(.plain)` and `onTapGesture` hit glyphs only (text/icon), not padding, spacers, or empty card space. This has shipped in every Emmber SwiftUI app.

## Required pattern

On the control, immediately before `.buttonStyle(.plain)` or `.onTapGesture`:

```swift
.contentShape(Rectangle())
.buttonStyle(.plain)
```

- Hit area ≥ 44pt
- Prefer `Button` / `NavigationLink` in `List` over overlay gestures

On day one of a **new** SwiftUI app, copy `.cursor/rules/swiftui-tap-targets.mdc` (`alwaysApply: true`) and `AGENTS.md` into the repo.
