# Evergreen

The app that runs your parents' care. A radically simple iPhone app for adult children
coordinating an aging parent's life — emergency-ready in 15 minutes.

**Status: v1 scaffold.** Architecture, data models, and all core screens are in place;
the app target has not yet been compiled on a Mac (scaffolded in a Linux environment —
see notes). The `EvergreenCore` package (parsers, vault Q&A, summary formatting) **is**
fully unit-tested and green: `cd EvergreenCore && swift test` runs on macOS or Linux.

- Product plan: [docs/PRODUCT.md](docs/PRODUCT.md)
- Architecture and decisions: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- Roadmap: [docs/ROADMAP.md](docs/ROADMAP.md)

## Getting started (on a Mac)

Requirements: Xcode 16+, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
xcodegen generate
open Evergreen.xcodeproj
```

Set your development team in Signing & Capabilities, then build for an iOS 18+
simulator or device. The iCloud capability (CloudKit) and camera usage are declared
in `project.yml`.

## Cursor / agents

SwiftUI `.buttonStyle(.plain)` and `onTapGesture` only hit glyphs unless the control has `.contentShape(Rectangle())` immediately before the style or gesture. Always-on rule: `.cursor/rules/swiftui-tap-targets.mdc`.

## First tasks after opening in Xcode

1. Build; fix anything the compiler flags (this scaffold was written off-Mac and is
   expected to need minor touch-ups, not restructuring).
2. Replace the bundle identifier prefix (`com.example.evergreen`) with your own.
3. Create the App Store Connect subscription products matching
   `Services/SubscriptionManager.swift` product IDs.
4. Run onboarding end to end and time it — the product promise is under 15 minutes.

## v1 surfaces

| Tab | What it does |
|---|---|
| Today | What needs attention: care insights, today's med checklist, visit scribe, appointments, tasks, updates |
| Emergency | The live emergency profile; one-page PDF export for the ER intake desk |
| Vault | Scan any document, on-device OCR, browse by category, search |
| Circle | Shared timeline, assignable tasks, family members |
