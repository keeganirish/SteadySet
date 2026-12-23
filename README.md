# SteadySet

A free, ad-free strength-training tracker for iOS: fast set logging, daily streaks and
widgets, built offline-first in SwiftUI.

<p>
  <img src="docs/screenshots/summary.png" width="200" alt="Summary screen with today's workout, an 84-day streak and this week's workout days">
  <img src="docs/screenshots/workout.png" width="200" alt="Workout screen with logged bench press sets and a running rest timer">
  <img src="docs/screenshots/progress.png" width="200" alt="Chart of the top bench press set per workout since October">
  <img src="docs/screenshots/plan.png" width="200" alt="Recommended full-body plan at the end of setup">
</p>

Screenshots are from the iOS Simulator with sample training data.

## Purpose

Most lifting apps put core features behind a subscription or surround the logging screen
with social feeds and upsells. SteadySet includes every feature lifters use, with nothing
behind a paywall, and logging a set takes one or two taps.

## v1 scope

- Set logging designed for use between sets, with the rest timer as a Live Activity on the
  Lock Screen.
- Routines built once and started in one tap.
- Progress: personal records, estimated one-rep max and volume per exercise.
- Daily streaks: completed workout days and scheduled rest days count, and a missed workout
  resets the streak.
- Five Home Screen widgets: streak, this week, today's workout, recent record and weekly volume.
- Rest-timer alerts through local notifications, with no push server.
- Apple Health: saves finished workouts and reads body weight to estimate calories. Health data
  stays on the device.
- Full use offline, with no account.
- Full data export as a backup file or CSV, restore from a backup, and an option to erase all data.

Out of scope: social feeds, progress photos, ads and a paid tier.

## Planned

- Optional sign-in and sync across devices through Supabase. The app has no sync code yet.
- Account deletion that removes the account's data from the server, shipped with sync.

## Stack

| | |
|---|---|
| UI | SwiftUI, iOS 17+, Swift 6 with strict concurrency |
| Local storage | SwiftData with a versioned schema |
| Platform | WidgetKit, ActivityKit, HealthKit, local notifications |
| Planned sync | Supabase (Postgres + Auth) on the free tier, row-level security on every table |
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
    Data/Backup       backup file and CSV export
    Data/Snapshot     summary file the widgets read
    Data/Health       HealthKit
```

- Local-first: the device is the source of truth, and every write lands in SwiftData.
- Records are ready for sync: each has a client-generated UUID and a revision ordered by a
  hybrid logical clock rather than raw device time, and deletes are soft
  ([ADR 0001](docs/adr/0001-hybrid-logical-clock-for-sync.md)).
- Planned: `Data/Sync` will push idempotent upserts from a persistent queue. It will not depend
  on `Data/Health`, so nothing read from HealthKit can reach a sync payload.
- Features are Swift packages (Dashboard, Logging, Onboarding, Routines, Settings) that never
  import each other or use SwiftData directly; they go through repositories.

Significant decisions are recorded as ADRs in [`docs/adr/`](docs/adr/).

## Engineering standards

Priorities, in order: security (protection, privacy, data integrity), maintainability,
simplicity. The full rulebook is [`ENGINEERING.md`](ENGINEERING.md); each rule states how
it is enforced (CI, a git hook or review). Main points:

- Small Conventional Commits, PRs under 400 lines, rebase-only merges into a protected `main`.
- Coverage gates: Domain 90%, Data 75%, view models 70%.
- Lint rules for force unwraps, swallowed errors, hardcoded strings and colours, and direct
  `Date()` calls in logic.
- Secrets scanning in CI, and a check that every table in a Supabase migration has RLS.

[`docs/ai-pitfalls.md`](docs/ai-pitfalls.md) explains the failure modes these rules guard
against. Security reports: see [`SECURITY.md`](SECURITY.md).

## How this was built

I directed SteadySet and set its standards. Claude wrote the code.

My part:

- Set the priorities: security and maintainability.
- Gave Claude the values to follow and the pitfalls to look for, and set some of the rules.
- Decided what Claude could settle alone and what it had to bring to me.
- Made the product decisions, such as replacing the weekly target with a daily streak
  ([#48](https://github.com/keeganirish/SteadySet/pull/48),
  [#50](https://github.com/keeganirish/SteadySet/pull/50)) and setting the weight-increase rule
  ([#47](https://github.com/keeganirish/SteadySet/pull/47)).
- Set the vision and principles for the development workflow: what it had to produce, and
  guidance on how to get there. The implementation was left to Claude.

Claude's part:

- Wrote the Swift code.
- Designed and built the workflow to that brief, including the automatic checks on every change.
- Refined some of my rules into the full standard in [`ENGINEERING.md`](ENGINEERING.md).
- Fixed the bugs that the pre-release check found, such as lost notes and overwritten sets.

## Contributing

Workflow, setup and repository settings are in [`CONTRIBUTING.md`](CONTRIBUTING.md).

```sh
scripts/bootstrap.sh   # one-time: install git hooks
scripts/verify.sh      # same checks as CI; the app build and UI tests need macOS
```

## License

Code is released under the [MIT License](LICENSE).

The SteadySet name, logo and app icon are not covered by the MIT License and may not be
used to identify a fork or derivative app.
