# 0005. Give widgets a summary snapshot instead of the database

- Status: accepted
- Date: 2026-12-18

## Context

The Today's workout, Streak ring and This week widgets show the routine due next, the daily
streak and this week's days. Widget extensions run in their own process with a tight memory
limit, and the system renders their timelines ahead of time. The streak and the week change at
midnight even when nothing new is logged: a workout day left undone becomes missed, and a rest
day adds to the streak. Changes a widget extension makes to a shared SwiftData store are not
reliably seen by a running app (Apple Developer Forums threads 764421 and 791794).

## Decision

A `Snapshot` package in `Packages/Data` holds `SummarySnapshot`: plain Codable values with one
entry for now and one for each of the following midnights, computed with the same
`DaySummary` the Summary tab uses. The app writes it to a JSON file in the App Group container
whenever workouts or routines change, then asks WidgetKit to reload. Widgets only read that
file and use its entries as their timeline. Actions started from a widget run in the app's
process, so the database has a single writer. The package depends only on `Domain` and
Foundation, and is a local path rather than third-party code.

## Alternatives considered

| Option | Why not |
|---|---|
| Widgets read the SwiftData store | Two processes on one store, the sync issues above, and the database layer inside the memory-limited extension. |
| Widgets compute from raw routines and workouts | Moves schedule logic into the extension for no gain; the app already computes the same values. |
| Share through `UserDefaults` | Meant for small settings, not a week of entries; a file is atomic and easy to inspect. |

## Consequences

Widgets stay small and never write. The app must rewrite the snapshot after every change that
affects the summary, or widgets show stale data until the next write. Entries assume nothing
new is finished, which is exactly what the next write corrects. The file uses protection until
first unlock so Lock Screen widgets can read it while the phone is locked.
