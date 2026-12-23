# 0007. Save finished workouts to Apple Health through one recorder

- Status: accepted
- Date: 2026-12-19

## Context

The spec asks for workouts to appear in Apple Health. HealthKit may be imported only in
`Data/Health` (A-05), permission must be asked at the moment of use (P-05), and Health data
never leaves the device (S-06). Health access is granted per device, so the choice to save
belongs to the device rather than to the synced profile. Saving an edited workout again must
not add a second copy.

## Decision

A `Health` package in `Packages/Data` implements Domain's `HealthRecorder`. Saving is off
until the person turns it on in Settings, which is when HealthKit asks for permission to
write workouts and energy and to read body weight. The on or off choice is kept in this device's
`UserDefaults`. A finished workout is written with `HKWorkoutBuilder` as traditional strength
training, with the workout's ID as `HKMetadataKeySyncIdentifier` and its revision time as
`HKMetadataKeySyncVersion`, so a later edit replaces the earlier copy. HealthKit calls sit in
one small client behind an internal protocol; the mapping and on or off logic are tested
through it. The package depends only on `Domain` and is a local path, not third-party code.

## Alternatives considered

| Option | Why not |
|---|---|
| Ask for Health permission at first launch | Asks before the person knows why (P-05). |
| Store the choice in `UserProfile` | The profile will sync to other devices, where Health access differs. |
| `HKWorkout(activityType:start:end:)` | Deprecated in iOS 17 in favour of `HKWorkoutBuilder`. |

## Consequences

Workouts appear in Health and the Fitness app with their duration. When Health has a body
weight, the workout also carries an active energy estimate: 3.5 MET (2024 Adult Compendium
of Physical Activities, code 02054) less the 1 MET spent at rest, times body weight times hours.
Health counts resting energy separately. The body weight is read
only for this and is never stored or synced. Deleting a workout deletes its Health copy and the
energy sample, which is filed under its own sync identifier. Saves happen in the app while it is open, since
HealthKit can refuse writes while the device is locked. The HealthKit client cannot run in
CI, so its few lines need a check on a device before each release.
