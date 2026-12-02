# Lingoria — iOS code samples

> Curated, hand-picked Swift files from **[Lingoria](https://deniz3448.github.io/lingoria)** — an AI-powered language-learning iOS app, [live on the App Store](https://apps.apple.com/app/id6769572261).

[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white)](https://swift.org)
[![iOS](https://img.shields.io/badge/iOS-17%2B-000000?logo=apple&logoColor=white)](https://deniz3448.github.io/lingoria)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-Native-0A84FF?logo=swift&logoColor=white)](https://developer.apple.com/swiftui/)

The full app is closed-source. This repository contains representative excerpts so reviewers and collaborators can see the kind of code I write, the patterns I reach for, and the level of polish on the production codebase. It is **deliberately not a buildable project** — each file references internal types (`AppState`, `VocabularyContent`, `Palette`, `Spacing`, …) that live in the private app target. The pattern is what's on display, not the binary.

🌐 **App website:** [deniz3448.github.io/lingoria](https://deniz3448.github.io/lingoria)
📦 **Marketing site repo:** [Deniz3448/lingoria](https://github.com/Deniz3448/lingoria)

---

## What's in here

### Persistence

| File | What it shows |
|---|---|
| `Sources/Persistence/AccountStore.swift` | Per-user local snapshot keyed by `"provider:userId"`. Survives sign-out so sign-back-in restores XP/badges/level/saved-words instantly, before the network round-trip resolves. Salted SHA-256 for email-account password hashes (no plaintext stored). |
| `Sources/Persistence/StatePersistence.swift` | Codable persistence with a **prior-good-blob backup**. If a release ships a schema break and the primary blob fails to decode, `load()` falls back to the backup — a single bad release can't wipe a user's progress. Defensive decoder defaults every field, so adding a new key never invalidates an old save. |

### Networking

| File | What it shows |
|---|---|
| `Sources/Networking/OfflineQueue.swift` | Offline-first write pattern: failed network operations are marked as dirty flags per kind (not persisted operation logs); `ReachabilityWatcher` (`NWPathMonitor`) re-fires them when connectivity returns. Foreground events double as backup re-drains. |

### Engagement

| File | What it shows |
|---|---|
| `Sources/Engagement/WeaknessAggregator.swift` | Pure function over the user's `WordStat` history → top-5 weakest words + top-3 weakest CEFR bands. Composite score = miss-rate × recency-decay (7-day half-life) × CEFR-difficulty × capped error count. Drives the Practice Hub's "you should review these" suggestions. |
| `Sources/Engagement/StreakMilestone.swift` | Tiered streak celebrations (7 / 30 / 100 / 365 / 1000) modelled as a single enum that owns its copy, animation timing, backdrop gradient, SF Symbol and reward weight. Keeps the celebration view dumb — all the design intent lives in the domain. |

### Design System

| File | What it shows |
|---|---|
| `Sources/DesignSystem/FeedbackKit.swift` | Centralized haptics. Every call re-reads `UserDefaults["haptic"]` so the Settings toggle takes effect app-wide immediately — no caching, no observer wiring. |
| `Sources/DesignSystem/Tokens/Colors.swift` | Design-token palette. App is pinned to light mode by design (warm cream + amber + gold), so no -dark variants. |
| `Sources/DesignSystem/Tokens/Typography.swift` | Type ramp on top of `.system(...)` so accessibility size scaling stays intact. Rounded design for the numerics ramp. |
| `Sources/DesignSystem/Components/PrimaryButton.swift` | Reusable CTA button. Four visual styles, built-in pressed scale, haptic-on-tap through `FeedbackKit`. |

---

## What's NOT in here (and why)

- **Auth + Supabase services.** They carry the real project URL and the anon key. Both are gitignored in the app target.
- **StoreKit 2 + subscription logic.** The full purchase / restore / `appAccountToken` binding / server-verification flow lives in the private repo. Publishing it would help bypass the subscription gate.
- **Apple Server Notifications webhook (`apple-notifications` Edge Function).** Cryptographically verifies Apple's JWS signature; not interesting to a fork attacker but also not for public consumption.
- **Lesson, exam, book content.** The CEFR-graded vocabulary (~600 entries), grammar primers, lesson chapters, level-transition exams, in-app books — these are the actual product, not the framework. They stay closed.
- **AI tutor prompt graphs and scenario catalog.** Each scenario is several hundred carefully tuned tokens; ditto for the level-exam scoring prompts.
- **Activation-code redemption logic.** Server-side (`redeem_activation_code` RPC + `activation_codes` table) — exposing the client-side validator would invite forged-code attempts.

---

## Architecture in one breath

- **SwiftUI / iOS 17+ / Swift 6** strict concurrency. `@Observable` on view models and the central `AppState`.
- **Supabase** (Postgres + Row-Level Security + Edge Functions + Auth) for backend.
- **StoreKit 2** with `appAccountToken` binding so a purchase by one Lingoria account on a shared Apple ID doesn't surface as premium for every account on that device.
- **AccountStore** — per-Supabase-uuid local snapshot, survives sign-out.
- **`AppState`** debounces persistence at 200 ms; `persistImmediately()` for events that must survive immediate process kill (sign-out, background, IAP completion).
- **Cross-device sync** through `activity_signals.state_blob`: progress fields pushed on every persist, merged on `applyServerSession()` (max for monotonic counters, union for sets, newer-wins for dates).
- **Date-spoofing protection** — `lastClockSnapshot` blocks streak-bumps when the device clock has been moved backwards.
- **Streak freeze + repair** — Duolingo-style: tokens auto-consume on missed days; if tokens run out, a 48 h manual-repair window holds the chain.

## License

Code samples © 2026 Deniz Bora Uğur. All rights reserved. Provided for review purposes; not a permissive-licensed library. Reach out at [denizbora2006@gmail.com](mailto:denizbora2006@gmail.com) before reusing any of this in your own product.
