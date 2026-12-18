# SteadySet

A free, ad-free strength-training tracker for iOS. Fast set logging, weekly streaks and
widgets, built offline-first in SwiftUI with Supabase sync.

> **Status: pre-development.** The engineering rules, CI and repository settings are in
> place; the Xcode project and app code come next. Nothing here is runnable yet.

## Why

Most lifting apps put the features people want behind a subscription or bury the core
loop under social feeds and upsells. SteadySet is the opposite bet: every feature you
actually want, nothing behind a paywall, and logging a set takes a tap or two.

## Planned for v1

- **Set logging** built for the gym floor, with a rest timer as a Live Activity on the
  Lock Screen.
- **Routines** you build once and start in one tap.
- **Progress**: personal records, estimated one-rep max and volume per exercise.
- **Weekly streaks**: a thin ring that fills as you hit your weekly target, on the dashboard,
  the widget and the app icon.
- **Two Home Screen widgets**, including this week's streak.
- **Reminders** through local notifications; no push server.
- **Apple Health** integration (such as body weight) that stays on the device and is never synced.
- **Works offline and signed out.** Sign in only if you want sync across devices.
- **Your data is yours**: full export, and account deletion that removes it from the server.

Out of scope on purpose: social feeds, progress photos, ads, a paid tier.

## Stack

| | |
|---|---|
| UI | SwiftUI, iOS 17+, Swift 6 with strict concurrency |
| Local storage | SwiftData with versioned schemas and migration tests |
| Sync | Supabase (Postgres + Auth) on the free tier, row-level security on every table |
| Platform | WidgetKit, ActivityKit, HealthKit, local notifications, MetricKit |
| Tooling | SwiftLint, `swift format`, Periphery, gitleaks, GitHub Actions |

No third-party analytics, ads or crash-reporting SDKs. The project's running cost is $0
beyond the Apple Developer Program fee.

## Architecture

```
App (composition root)
 └─ Features/*        SwiftUI views + @Observable view models
     └─ Domain        pure Swift: models, business rules, unit and date math
         ↑
    Data/Persistence  SwiftData repositories (soft delete, ModelActor)
    Data/Sync         Supabase client, persistent sync queue
    Data/Health       HealthKit, isolated from Sync
```

- **Local-first.** The device is the source of truth; every write lands in SwiftData first
  and syncs later through a queue that survives app kills and offline stretches.
- **Conflict handling.** Last-writer-wins per set, ordered by a hybrid logical clock or a
  server timestamp, never raw device time (the choice gets an ADR). Deletes are soft, and pushes are idempotent upserts keyed on a
  client-generated UUID, so a retry can never duplicate a set.
- **Health data cannot leak by construction.** `Data/Sync` has no dependency on
  `Data/Health`, so nothing read from HealthKit can reach a sync payload.
- **Feature modules are Swift packages** (Logging, Routines, Progress, Health, Settings) that
  never import each other or touch SwiftData directly; they go through repositories.

Significant decisions are recorded as ADRs in [`docs/adr/`](docs/adr/).

## Engineering standards

Priorities, in order: security (protection, privacy, data integrity), maintainability,
simplicity. The full rulebook is [`ENGINEERING.md`](ENGINEERING.md), and each rule says how
it's enforced: CI, a git hook or review. Highlights:

- Small Conventional Commits, PRs under 400 lines, rebase-only merges into a protected `main`.
- Coverage gates: Domain 90%, Data 75%, view models 70%.
- Lint rules for force unwraps, swallowed errors, hardcoded strings and colours, and direct
  `Date()` calls in logic.
- Secrets scanning on every push; RLS checked on every Supabase migration.

[`docs/ai-pitfalls.md`](docs/ai-pitfalls.md) explains the failure modes these rules guard
against. Security reports: see [`SECURITY.md`](SECURITY.md).

## Contributing

Workflow, setup and repository settings are in [`CONTRIBUTING.md`](CONTRIBUTING.md).

```sh
scripts/bootstrap.sh   # one-time: install git hooks
scripts/verify.sh      # same checks as CI (needs the Xcode project)
```

## License

Code is released under the [MIT License](LICENSE).

The SteadySet name, logo and app icon are not covered by the MIT License and may not be
used to identify a fork or derivative app.
