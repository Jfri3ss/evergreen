# Evergreen — Product Plan

> Working codename. Trademark/App Store name search required before launch.

## One-liner

The app that runs your parents' care. A radically simple iPhone app for adult children
coordinating an aging parent's life — emergency-ready in 15 minutes.

## The problem

63 million Americans are family caregivers (AARP, 2025). They coordinate a parent's
medications, doctors, documents, and siblings through group texts, paper binders, and
panic. Average out-of-pocket spend: ~$7,200/year. The existing apps are cluttered,
2015-era utilities; the "category leader" coordination app is a ~5-person company with
<$1M revenue after a decade. Nobody has built the opinionated, beautiful version.

## The user

- **Buyer/organizer:** adult child, typically 45–60, peak earning years, often managing
  care from another city. Pays for the whole family.
- **The circle:** siblings and helpers, invited by the organizer.
- **The parent:** not required to use the app in v1 (deliberate — adoption killer avoided).

## v1 scope — three things only

Documented failure mode of every caregiving app: feature bloat that adds to the mental
load. v1 ships exactly three surfaces plus onboarding. Everything else is roadmap.

1. **Emergency-ready profile.** Set up in ~15 minutes. If dad lands in the ER tonight,
   every medication, allergy, condition, insurance card, and doctor is on your phone and
   exportable as a one-page PDF for the intake desk. This is the activation hook and the
   moment of truth the product is judged on — not daily engagement.
2. **The vault.** Photograph anything — pill bottles, discharge papers, insurance cards,
   power of attorney. On-device OCR makes it searchable; ask it questions ("what's mom's
   Medicare number?"). Data gravity = the moat.
3. **The circle.** Shared timeline of updates, appointments, and tasks with assignment,
   replacing the sibling group text. Every customer invites 2–4 family members —
   acquisition is built into usage.

Explicitly **not** in v1: doctor-visit scribe (commodity — funded competitors give it
away free; it becomes a v1.1 feature, not the paid hook), parent-facing app, medication
reminders/adherence, health-device integrations, Android, web.

## Business model

- Family plan subscription: **$99–149/year, one payment covers the whole circle.**
  Measured willingness to pay for caregiving tech is $50–70/month, so annual family
  pricing is deliberately under the ceiling. Hard paywall after trial-length experience
  of the emergency profile (hard paywalls outperform freemium in this category's data).
- Reserve upside (v2+): referral revenue — home care, elder law, pharmacy (this is where
  the big money in the category has historically flowed), and the employer-benefit
  channel as an expansion option, not a dependence.

## Positioning

"Be ready before the emergency." Warm, calm, competent — the opposite of a healthcare
portal. Design language: generous type, large touch targets (the buyer is 45–60),
zero clutter, no gamification, no streaks.

## Known risks (eyes open)

1. **Consumer subscription in this category is unproven at scale** — every big winner
   pivoted B2B or monetized commerce. Bet: no one has shipped a great product. Test by
   shipping the real thing to families in active caregiving, not by surveys.
2. **Trust/privacy is existential.** On-device processing wherever possible, no data
   sales ever, plain-language privacy policy. HIPAA does not directly bind a consumer
   app, but behave as if it does.
3. **Distribution** happens at the crisis moment: content/SEO around "parent just
   diagnosed with X — what do I do", hospital discharge planners, elder-law attorneys.
