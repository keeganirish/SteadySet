# 0001. Order sync conflicts with a hybrid logical clock

- Status: accepted
- Date: 2026-12-18

## Context

SteadySet is local-first: every edit lands in SwiftData on the device and syncs to Supabase
later, possibly hours later from a gym with no signal. Two devices can edit or delete the
same set while offline. The spec settles on last-writer-wins per record with soft deletes;
A-08 requires the ordering to come from a hybrid logical clock (HLC) or a server timestamp,
never raw device time, because phone clocks drift and can be changed by hand.

Requirements: works offline, deterministic on every device, no extra running cost, and a
user's most recent deliberate edit is never silently discarded.

## Decision

Every syncable record carries a `revision`, an HLC timestamp (`HybridTimestamp`) issued by
a per-install `HybridLogicalClock` (Kulkarni et al., 2014). Merging two versions keeps the one
with the greater revision (`Revisioned.merged(with:)`); ties break on a random per-install
node ID, so the order is total. A soft delete is a new revision with `deletedAt` set and
merges like any other edit. Revisions are stored and sent as a fixed-width string whose text
order equals timestamp order, so the server upsert can enforce the same rule with
`WHERE excluded.revision > table.revision`. Each device persists its clock's latest value and
observes every revision it pulls, so its next edit sorts after everything it has seen.

## Alternatives considered

| Option | Why not |
|---|---|
| Raw device `updatedAt` | A phone with a slow clock loses every conflict, even for edits made after seeing the other device's change. |
| Server-assigned timestamp | Orders by when a push arrives, not when the edit happened: a workout logged offline on Saturday and synced Monday would overwrite a correction made on Sunday. |
| Per-field merge or CRDTs | More correct for concurrent edits to different fields of one set, but far more code and schema for a case that's rare in a single-user app. Revisit if reports of lost edits appear. |
| Vector clocks | Detect concurrency instead of ordering it, which then needs a UI to resolve; overkill for one user's devices. |

## Consequences

- Clock skew between devices can't reorder causally related edits. Truly concurrent offline
  edits still resolve by wall time, which is the expected LWW behaviour.
- An edit made after a delete restores the record; a delete made after an edit removes it.
  Both are covered by tests.
- A device with its clock far in the future drags other devices' clocks forward when they
  sync. Ordering stays correct; only the stored milliseconds look odd. A drift cap was rejected
  because refusing to advance would make the user's next local edits lose.
- The node ID is random per install and never derived from the device or account (privacy).
- The server must store `revision` as text and compare it in the upsert; that lands with the
  sync tables and their RLS tests.
