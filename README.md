# SteadySet

A free, ad-free strength-training tracker for iOS: fast set logging, weekly streaks and
widgets, built offline-first in SwiftUI with Supabase sync.

Status: in development and not yet on the App Store. Routines, workout logging with a rest
timer, and workout history are implemented on local storage. Sync, streaks, widgets, Live
Activities and Health are not built yet.

## Purpose

Most lifting apps put core features behind a subscription or surround the logging screen
with social feeds and upsells. SteadySet includes every feature lifters use, with nothing
behind a paywall, and logging a set takes one or two taps.

## Planned for v1

- Set logging designed for use between sets, with the rest timer as a Live Activity on the
  Lock Screen.
- Routines built once and started in one tap.
- Progress: personal records, estimated one-rep max and volume per exercise.
- Weekly streaks: a thin ring that fills toward the weekly target, shown on the dashboard,
  the widget and the app icon.
- Two Home Screen widgets, including the current week's streak.
- Reminders through local notifications, with no push server.
- Apple Health integration (such as body weight); Health data stays on the device and is never synced.
- Full use offline and signed out. Signing in is needed only for sync across devices.
- Full data export, and account deletion that removes the account's data from the server.

Out of scope: social feeds, progress photos, ads and a paid tier.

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

- Local-first: the device is the source of truth. Every write lands in SwiftData first and
  syncs later through a queue that survives app termination and offline periods.
- Conflicts resolve last-writer-wins per record, ordered by a hybrid logical clock rather
  than raw device time ([ADR 0001](docs/adr/0001-hybrid-logical-clock-for-sync.md)). Deletes
  are soft, and pushes are idempotent upserts keyed on a client-generated UUID, so a retry
  cannot duplicate a set.
- `Data/Sync` has no dependency on `Data/Health`, so nothing read from HealthKit can reach a
  sync payload.
- Features are Swift packages (Logging, Routines, Progress, Health, Settings) that never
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
- Secrets scanning on every push; RLS checked on every Supabase migration.

[`docs/ai-pitfalls.md`](docs/ai-pitfalls.md) explains the failure modes these rules guard
against. Security reports: see [`SECURITY.md`](SECURITY.md).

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
