# 0006. Back up to a versioned JSON file

- Status: accepted
- Date: 2026-12-19

## Context

Everything a person logs lives only in the on-device SwiftData store until sync exists, and
Delete All Data removes it for good. ENGINEERING.md P-04 requires that people can export all
their data. A backup also has to restore into a later version of the app, whose schema may
have changed, without losing or corrupting records.

## Decision

A `Backup` package in `Packages/Data` turns the stores' Domain values into one JSON file:
format version, export time, the profile, stored exercises (the person's own and edited
built-ins), routines, and every workout with its sets, including one in progress. The file
uses its own record types rather than the SwiftData entities or the Domain structs, so
neither can change the file format by accident. Keys name their units (`grams`,
`restSeconds`), enums are written as their raw values, dates as ISO 8601 with fractional
seconds, and each record keeps its revision so a restore can apply last-writer-wins and never
overwrite a newer edit. Keys are never renamed or removed; a breaking change raises the
version and keeps a reader for the old one. The package depends only on `Domain` and
Foundation, and is a local path rather than third-party code.

## Alternatives considered

| Option | Why not |
|---|---|
| Copy the SwiftData store file | Tied to the schema version and the store's internal layout; unreadable outside the app. |
| CSV of sets | Common in other apps for spreadsheets, but can't hold routines or the profile, so it can't restore. Could be added later as a second export. |
| Make Domain types `Codable` | The file format would change whenever a Domain property is renamed. |

## Consequences

Restore validates the whole file before writing anything, and merges: records already stored
with a newer revision are kept, and the file's settings apply to this install's profile. A
workout still in progress in the file is exported but not restored, since it would sit beside
the current one. Deleted exercises and
routines are in the file, marked deleted, so past workouts keep their names. Other deleted
records are not, so restoring an old backup brings back nothing the person deleted since, as long as the
deletion is still stored. The file is unencrypted; it goes wherever the person saves it, so
Settings says so before exporting.
