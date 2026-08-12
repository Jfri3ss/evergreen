# Evergreen — Architecture

## Stack

| Layer | Choice | Why |
|---|---|---|
| UI | SwiftUI, iOS 18+ | Native-only strategy; modern APIs; the buyer runs recent iPhones |
| Persistence | SwiftData (local-first) | Zero-backend v1; models double as the domain layer |
| Sync (v1) | CloudKit private database via SwiftData's built-in mirroring | Free, private-by-architecture, no server to run or breach |
| Family sharing (v1.5) | CloudKit shared zones (CKShare) or thin custom backend | See "Sync strategy" below — the one hard architectural problem |
| Document capture | VisionKit `VNDocumentCameraViewController` | Best-in-class scanning UX for free |
| OCR | Vision `VNRecognizeTextRequest` | On-device, private, fast |
| Vault Q&A | Protocol-driven (`VaultIntelligence`); keyword search now, on-device LLM (Foundation Models) or server LLM later | Ship without AI dependency; upgrade behind an interface |
| Payments | StoreKit 2 | Family-plan annual subscription |
| Export | UIGraphicsPDFRenderer | One-page ER handoff PDF |

## Sync strategy (the honest part)

SwiftData's automatic CloudKit mirroring covers **one user's devices** out of the box.
**Cross-user sharing (the circle) is the hard problem**: SwiftData does not natively
expose CKShare on custom zones. Options, in order of preference:

1. **v1.0:** single-organizer mode. The organizer owns all data; circle members receive
   read-only exports (PDF / share links). Ship the wedge without solving sharing.
2. **v1.5a:** drop to Core Data + `NSPersistentCloudKitContainer`, which *does* support
   CKShare, keeping the same model shapes.
3. **v1.5b:** thin backend (CloudKit Web Services or a small server) once Android/web
   pressure arrives anyway.

Decision deferred until v1 ships; the models are written CloudKit-compatible
(defaults on all properties, no unique constraints) to keep both paths open.

## Data model

```
CareRecipient (the parent) 1 ── * Medication 1 ── * DoseLogEntry (one "mark taken" per slot/day)
                            1 ── * Allergy
                            1 ── * Condition
                            1 ── * CareContact      (doctors, pharmacy, POA holder)
                            1 ── * InsurancePolicy
                            1 ── * VaultDocument    (scanned pages + OCR text)
                            1 ── * TimelineEntry    (updates, appointments, med changes)
                            1 ── * CareTask         (assignable to circle members)
CircleMember (family/helpers) — flat list in v1; becomes CKShare participants in v1.5
```

The **emergency profile is not a stored object** — it is a live view over
(recipient + meds + allergies + conditions + insurance + contacts), so it can never
be stale.

## Project layout

```
EvergreenCore/    local SwiftPM package: pure-Foundation domain logic
  Sources/        vault Q&A engine, medication-label parser, insurance-card
                  parser, emergency summary formatter, schedule parser +
                  dose checklist, care-insight engine, notification planner
  Tests/          runs on any platform (verified on Linux) — `swift test`
Evergreen/
  App/            entry point, root tab shell, paywall gate
  DesignSystem/   theme tokens + shared components
  Models/         SwiftData @Model classes (+ mapping into EvergreenCore types)
  Features/
    Onboarding/   first-run: create parent profile fast
    Today/        home: care insights, scribe entry, what needs attention
    Emergency/    the profile, add/edit editors, PDF + text export
    Vault/        scanner, OCR, document browser, Q&A, smart import
    Circle/       timeline, tasks, members
    Scribe/       consent → record → review; posts summary, vaults transcript
    Shared/       out-of-process system pickers (contacts, calendar event)
    Paywall/
    Settings/
  Services/       StoreKit 2, app lock, visit recorder, widget bridge,
                  notification scheduler (local only)
EvergreenWidgets/ widget extension: emergency profile on the Lock Screen
EvergreenTests/   SwiftData-layer tests (require Xcode)
project.yml       XcodeGen manifest (generates Evergreen.xcodeproj)
```

**Widget data path:** the app serializes an `EmergencySnapshot` (Codable, in core)
into the shared app group on backgrounding; the widget renders it and deep-links to
the Emergency tab via `evergreen://emergency`. The widget never touches SwiftData.

**Scribe privacy:** on-device speech recognition is *required* when supported
(`requiresOnDeviceRecognition`), audio is never written to disk, and consent is a
blocking step in the flow, not a checkbox.

**Core/app split rule:** anything that doesn't need SwiftUI, SwiftData, or UIKit
lives in `EvergreenCore` so it can be tested off-Mac and reused by future targets
(widgets, watch, server). The app maps its models into core types at the boundary.

## Privacy posture

- Everything on-device or in the user's private iCloud; we run no server in v1.
- OCR and (future) vault Q&A on-device first.
- Recording features (v1.1 scribe) ship with consent flows and state-by-state
  two-party-consent handling.
- No analytics SDKs in v1 beyond StoreKit; add privacy-respecting telemetry later.
