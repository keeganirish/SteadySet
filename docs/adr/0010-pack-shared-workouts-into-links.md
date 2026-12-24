# 0010. Pack shared workouts into the link itself

- Status: accepted
- Date: 2026-12-23

## Context

People send routines to friends by text, and a tap opens them in the app. This has to cost $0,
work without an account and keep the workouts off any server. Messages have to carry the link
whole, so it must be short, and anyone can write one, so the app can't trust what it reads.

## Decision

The workouts are packed into the part of a web address after `#`, which browsers don't send to
the server. The packed part is base64url text holding a compact byte layout and a CRC-32
checksum, with a dash after every 64 characters. It is at most 1,900 characters and seven
routines, one for each day of the week. It holds names, days, exercises, sets, rep ranges and rest.
The types that are packed have no field for weights, places, history or the sender.

| Part | Bytes |
|---|---|
| Format version, currently 1 | number |
| Routine count, then each routine: | number |
| – name | length in bytes, then UTF-8 |
| – weekdays | number, one bit per day from Sunday (1) to Saturday (64) |
| – exercise count, then each exercise: | number |
| – – built-in exercise | position in `ExerciseLibrary` plus one |
| – – custom exercise | 0, name, muscle group position, equipment position |
| – – sets, lowest reps, highest minus lowest reps | three numbers |
| – – rest | seconds plus one, or 0 for the receiver's default |
| CRC-32 of everything above, as in zip | 4, highest byte first |

A number is stored seven bits at a time, lowest first, with the top bit set on every byte but
its last, and at most three bytes.

A reader checks the page address, the length, the checksum and then the version. Any value the
app would refuse if typed makes the whole link unreadable. The checksum detects damage and is
not a signature: a link proves nothing about who made it.

## Alternatives considered

| Option | Why not |
|---|---|
| Compressed JSON | In a size test with made-up routines, a five-day week took 224 characters instead of 286, but one day took 88 instead of 66. Both fit, and expanding untrusted compressed data needs its own limits and a compression library in the app. |
| A short link to workouts stored on a server | Needs a backend and makes SteadySet the host of other people's content. |
| A file attachment | Takes more taps to open, and does nothing for someone without the app. |

## Consequences

Sent links live in message threads for years, so version 1 must always open. `ExerciseLibrary`,
`LinkFormat.muscleGroups` and `LinkFormat.equipment` can only be appended to. Every later version
keeps the base64url text, the trailing checksum and the leading version number, so an older app
can tell a newer link from a damaged one. An exercise added in a later version also asks the
receiver to update.

The dashes and the length limit come from tests with links pasted into Messages on an iPhone
(2026-12-23). Without regular dashes, a link with 254 characters in a row opened and one with 539
was cut at `#`, so the workouts arrived as plain text. With a dash at least every 67 characters,
links of up to 1,960 characters in total opened. Base64url also uses dashes, so a reader removes
the added ones by position.
