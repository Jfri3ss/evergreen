# Evergreen — Roadmap

## v1.0 — "Ready before the emergency" (this scaffold)

- [x] Project scaffold: SwiftUI + SwiftData, XcodeGen manifest
- [x] Onboarding: parent profile in under 15 minutes (meds, allergies, insurance, doctors)
- [x] Emergency profile with PDF + plain-text share, add/edit for every section
- [x] Vault: VisionKit scanning, on-device OCR, category browsing, keyword search
- [x] Smart import: pill-bottle label → medication, insurance card → policy (EvergreenCore parsers, unit-tested)
- [x] Circle: timeline of updates + assignable tasks (single-organizer; sharing read-only)
- [x] StoreKit 2 family-plan subscription + post-onboarding paywall (soft gate)
- [ ] First Xcode build: compile, fix flags, run on device (scaffolded off-Mac)
- [ ] iCloud sync for the organizer's own devices (flip `cloudKitDatabase` + portal setup)
- [ ] App icon, App Store Connect products, TestFlight
- [ ] Ship to 5 families in active caregiving; judge on the moment of truth, not DAU

## v1.1 — The scribe (commodity feature, included in the plan)

- [x] Record doctor visits with a first-class consent step; on-device speech
  recognition required when the device supports it
- [x] Heuristic visit summary (med changes / to-dos / key points, unit-tested)
  posted to the timeline; full transcript saved to the vault (searchable, askable)
- [x] Refill tracking on medications + "needs attention" insights on Today
  (CareInsightEngine, unit-tested)
- [x] Lock Screen + Home Screen widget: emergency profile one tap away
  (app-group snapshot bridge, deep link)
- [x] Medication schedules: free-text schedule parsed into dose slots
  (MedicationScheduleParser, unit-tested), Today's meds checklist with
  one-tap dose logging, and a "no doses marked" insight
- [x] Local notifications: dose reminders per slot (user-adjustable times),
  refill alerts (week-out + due day), appointment prep the evening before
  (NotificationPlanner, unit-tested; opt-in, requested in context)
- [x] Contact picker for the care team (out-of-process system UI, no
  Contacts permission needed)
- [x] Add appointments to the family calendar via the system event editor
  (out-of-process on iOS 17+, no Calendar permission needed)
- [ ] Summary quality upgrade: on-device LLM (Foundation Models) behind the same
  parser signature, heuristics as offline fallback
- [ ] Pill-bottle photo → structured medication entry (Vision + LLM parse;
  heuristic label parser already shipped)
- [ ] Vault Q&A upgraded from keyword search to LLM over OCR corpus

## v1.5 — True shared circle

- Cross-user sync: CKShare via Core Data mirror, or thin backend (decision gate:
  see ARCHITECTURE.md). Invites by iMessage link.
- Roles/permissions (organizer, family, helper, view-only)
- Lock Screen widget + Live Activity for appointments

## v2 — The care graph compounds

- Multiple parents per family; care handoff to new organizers
- Referral marketplace (home care, elder law, pharmacy) — the historical revenue center
  of this category, opt-in only, clearly labeled
- Employer-benefit channel as distribution expansion
- Stage escalation support: independent → assisted → memory care → estate

## Open questions

1. Real product name + trademark clearance (Evergreen is a codename).
2. Trial design: time-based vs. "emergency profile free, vault/circle paid".
3. Whether v1 requires sign-in at all (iCloud-only identity is possible and lovely).
