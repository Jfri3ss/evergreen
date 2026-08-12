# Evergreen — Roadmap

## v1.0 — "Ready before the emergency" (this scaffold)

- [x] Project scaffold: SwiftUI + SwiftData, XcodeGen manifest
- [ ] Onboarding: parent profile in under 15 minutes (meds, allergies, insurance, doctors)
- [ ] Emergency profile with one-page PDF export / ShareLink
- [ ] Vault: VisionKit scanning, on-device OCR, category browsing, keyword search
- [ ] Circle: timeline of updates + assignable tasks (single-organizer; sharing read-only)
- [ ] StoreKit 2 family-plan subscription + paywall
- [ ] iCloud sync for the organizer's own devices
- [ ] Ship to 5 families in active caregiving; judge on the moment of truth, not DAU

## v1.1 — The scribe (commodity feature, included in the plan)

- Record doctor visits (with consent), on-device or server transcription, plain-language
  summary + action items auto-posted to the circle timeline
- Pill-bottle photo → structured medication entry (Vision + LLM parse)
- Vault Q&A upgraded from keyword search to LLM over OCR corpus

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
