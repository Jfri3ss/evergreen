# Evergreen — Security & Compliance Posture

## Principle

The strongest posture available to a v1 consumer health app: **we run no server, so
the user's data never touches us.** Everything lives on-device and in the user's
private iCloud. There is no Evergreen database to breach, subpoena, or sell.

## Regulatory reality (v1, US)

| Regime | Applies to v1? | Why |
|---|---|---|
| HIPAA | **No** | We are not a covered entity or business associate. Family-entered data in a consumer app (like Apple Health) is outside HIPAA. |
| FTC Health Breach Notification Rule | **Yes** | Consumer health apps are squarely covered post-GoodRx (2023). Unauthorized disclosure = breach = notification duties + enforcement. |
| WA My Health My Data Act (and similar state laws) | **Yes** | Broad "consumer health data" definition, consent requirements, private right of action. Design to its standard nationally. |
| CCPA/CPRA | Yes (at scale) | Standard consumer-privacy obligations. |
| Recording consent laws | v1.1 scribe | 11 all-party-consent states. Scribe ships with explicit in-flow consent and state handling. |

**HIPAA triggers to watch:** (1) EHR/FHIR provider integrations, (2) employer/health-plan
channel (v2). Either makes us a business associate → BAAs, HIPAA-eligible infra, SOC 2.
Neither exists in v1; revisit at those decision gates.

## Commitments (product-level, non-negotiable)

1. No sale or sharing of user data. No advertising use of health data (also an App Store rule).
2. No third-party analytics/tracking SDKs in the app. (Currently: zero third-party dependencies at all.)
3. All intelligence on-device where feasible (OCR is; vault Q&A v1 is). Any future
   server-side AI is opt-in per feature with plain-language disclosure.
4. Plain-language privacy policy; App Store privacy nutrition label kept accurate.

## Technical controls

### Implemented in this scaffold
- Local-first SwiftData store; CloudKit **private database** only (encrypted at rest
  and in transit by Apple; end-to-end when the user enables Advanced Data Protection).
- On-device OCR (Vision). No document content leaves the device.
- iOS Data Protection entitlement: files encrypted until first device unlock.
- Biometric app lock (Face ID / Touch ID / passcode fallback), off by default,
  one toggle in Settings.
- Privacy shield: profile contents are redacted in the app switcher snapshot.
- Exported emergency PDFs are cleaned from the temp directory after sharing
  and swept at launch.
- No PHI in logs; no crash reporters.
- Reminders are **local notifications only** (no push server). Note: dose reminders
  name medications on the Lock Screen; whether previews show when locked follows the
  user's iOS "Show Previews" setting. Reminders are opt-in and one toggle to disable.
- Contacts and Calendar are reached only through **out-of-process system pickers**
  (CNContactPickerViewController, EKEventEditViewController): the app never requests
  Contacts/Calendar permission and receives only what the user explicitly selects.

### Deferred (with trigger points)
- Field-level encryption (CryptoKit) for the most sensitive strings — when we add
  any sync path other than Apple-managed CloudKit.
- Security audit / pen test — before TestFlight goes beyond friends-and-family.
- SOC 2 / HIPAA-eligible infrastructure — at the employer-channel or EHR-integration gate.
- Account recovery / legacy-contact story — v1.5 sharing design.

## Threat model notes

Primary realistic threats for this product: lost/stolen unlocked phone (mitigated by
app lock + data protection), oversharing via export artifacts (mitigated by temp
cleanup; exports are inherently user-initiated), and a future server breach (mitigated
by not having a server). The family-sharing feature (v1.5) is the next real attack
surface — invitation spoofing and over-broad member permissions — and must be
threat-modeled before it ships.
