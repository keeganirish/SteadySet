# 0004. Split each feature package into a view-model target and a view target

- Status: accepted
- Date: 2026-12-18

## Context

Features live in local Swift packages (`Packages/Features/*`) that depend on `Domain` and
`DesignSystem`. ViewModels must not touch SwiftUI or persistence (A-02) and need 70% coverage
(T-09), whose gate matches targets named `…ViewModels`. Most development happens without a
Mac: SwiftUI doesn't exist on Linux, so anything in the same target as a view can only be
compiled and tested by the macOS CI job, one slow round trip per mistake.

Feature tests also need a store that behaves like the SwiftData repositories, and every
feature would otherwise write its own.

## Decision

Each feature package has two targets: `<Feature>ViewModels` (Foundation, Observation and
Domain only) and `<Feature>` (SwiftUI views and string catalog). Only the view target depends
on the local `DesignSystem` package, for tokens and shared components such as the undo banner. Tests target the
view models. `Domain` gains a `DomainTestDoubles` library with an in-memory store that keeps
the repository contract (validation, stale-revision skip, soft-delete filtering) and a
predictable ID sequence; only test targets depend on it. The package dependencies added are
local paths, not third-party code.

## Alternatives considered

| Option | Why not |
|---|---|
| One target per feature | ViewModel logic could only be built and tested on macOS CI, and the compiler wouldn't stop a view model importing SwiftUI. |
| Mock stores in each feature's tests | The same contract written several times, drifting apart from the real repositories. |
| Test view models against the SwiftData store | Not available on Linux, and slower; the repository contract already has its own tests. |

## Consequences

- View models compile and run their tests on Linux; views are checked by the macOS CI build and UI tests.
- The coverage gate applies to every feature's view models by name.
- One more target per feature, and the app imports both.
- Routines and Logging are the first two packages laid out this way; later features follow it.
  Logging's view target joins Routines in depending on `DesignSystem` (progress ring, number entry).
- Dashboard follows the same layout: `DashboardViewModels` depends on `Domain` only, and the `Dashboard` view target adds `DesignSystem`.
- Onboarding follows the same layout: `OnboardingViewModels` depends on `Domain` only. The `Onboarding` view target adds `DesignSystem`.
- Settings follows the same layout: `SettingsViewModels` depends on `Domain` only. The `Settings` view target adds `DesignSystem`.
- Places follows the same layout: `PlacesViewModels` depends on `Domain` only. The `Places` view target adds `DesignSystem`. It is a separate
  package because the app opens its screens from several features, which never import each other.
- `DesignSystem` depends on `Domain` so every feature shows a domain value, such as a muscle group, under the same name.
