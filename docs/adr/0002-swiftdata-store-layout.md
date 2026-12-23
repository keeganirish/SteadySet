# 0002. Store data in a versioned SwiftData schema of plain columns

- Status: accepted
- Date: 2026-12-18

## Context

SwiftData on the device is the source of truth (local-first). The store is shared through an
App Group with the widgets and Live Activity, must survive every app update without losing a
set (D-05), and must map cleanly to Supabase rows for sync. SwiftData can persist almost any
Swift type, including `Codable` structs and enums, but how it encodes them is an implementation
detail that has changed between OS releases.

The `Data/Persistence` package depends on the local `Domain` package. That is a path
dependency, not a third-party one, but the dependency check (A-09) asks for an ADR whenever
a `.package(` line is added, and the decisions below need a record regardless.

## Decision

- One `VersionedSchema` per shipped schema, starting with `SchemaV1`, and a
  `SchemaMigrationPlan` from day one. A shipped schema is never edited; a change adds a version,
  a migration stage and a migration test.
- Entities are separate `@Model` classes, never the Domain types, and store only plain columns:
  `UUID`, `String`, `Int`, `Double`, `Date`, `Data`. Enums are stored by raw value, weights as
  grams, revisions as the sortable HLC text from ADR 0001.
- Every entity's `id` is `@Attribute(.unique)`, so inserting a record that already exists
  updates it instead of duplicating it (D-02).
- A routine's exercises are one JSON column on the routine, matching how they sync (as one
  record, ADR 0001). Workout sets are their own entity because they sync one by one.
- My Week is one record per weekday instead of days stored on each routine. "Save and Update
  Routine" rewrites a whole routine, so with sync a phone that was offline could undo a day
  swapped on another phone. One record per weekday also allows only one routine per day.
- A date switched to another place is its own record, identified by the date as text
  ("2026-12-23") so it stays the same day in every time zone.
- Records of release 1.1 were added to `SchemaV1` instead of a `SchemaV2`, because no build
  with `SchemaV1` had been installed outside development. The freeze starts with the first
  TestFlight build.
- When the plan's workout days change, the replaced schedule is kept as its own append-only row,
  so each past day of the streak is judged by the schedule in effect then. The row is written in
  the same save as the routine and is identified by that routine's revision.
  It stores its own end date, because revision times stay ahead once the phone's date was set ahead.
- A finished workout and a replaced schedule store the UTC offset the phone had at that moment.
  Their day is read with that offset, so changing time zone later can't move a workout to
  another day and break the streak. The offset is enough to name the day; a zone identifier would
  also record the person's region.
- The schema holds only fields the app uses, because removing one after release needs a
  migration. `GymProfile` stays although no screen uses it yet: release 1.1 needs it to switch
  training places, and workouts and routines already refer to it by ID. Superset
  groups and circumference measurements had no planned use and were removed before the first
  release.
- No SwiftData relationships. Records refer to each other by ID, as they will on the server, so
  a sync can arrive in any order without dangling or cascading deletes.
- CloudKit mirroring is explicitly off (`cloudKitDatabase: .none`).

## Alternatives considered

| Option | Why not |
|---|---|
| Mark Domain structs `@Model` | Domain would import SwiftData (breaks A-01), and every Domain change would be a schema change. |
| Store `Codable` enums and structs directly | Encoding is opaque and has broken across OS versions; raw columns map 1:1 to Postgres. |
| SwiftData relationships with cascade delete | Hard deletes contradict soft delete (D-01), and sync would have to order inserts by parent. |
| GRDB or Core Data | GRDB is a dependency for something the OS provides; Core Data is more code for the same store. |

## Consequences

- Mapping between entities and Domain types is explicit code with round-trip tests.
- Corrupt or unknown stored values surface as a typed error instead of a crash or a silent default.
- Queries across records (sets of a workout) are by ID predicate, not relationship traversal.
- SwiftData doesn't exist on Linux, so this package is built and tested only on the macOS runner.
