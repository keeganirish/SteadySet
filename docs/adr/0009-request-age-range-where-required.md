# 0009. Ask iOS for an age range only where the law requires it

- Status: proposed
- Date: 2026-12-23

## Context

California's Digital Age Assurance Act (AB 1043, amended by AB 1856) applies from January 1,
2027. A developer must request an age signal when an app is downloaded and launched, and may not
request one where no law requires it. The act has no exemption for free apps, and its open-source
exemption covers operating system providers. Texas SB 2420 has similar duties and is in force while
it is appealed. SteadySet has no feature that depends on age.

## Decision

At launch the app checks `AgeRangeService.isEligibleForAgeFeatures`, which iOS sets from the
person's location and account. When it is true, the app requests the age range with gates at 13,
16 and 18, once per app version. The answer is dropped: not stored, logged or sent. A failed
request is retried at the next launch. Phones before iOS 26.2 have no such API and are not asked.

## Alternatives considered

| Option | Why not |
|---|---|
| Do nothing because the app treats every age the same | The act requires the request itself, with penalties per affected child. |
| Ask everyone | Collects data without a need (P-01), and the act forbids it. |
| Keep the answer | Nothing uses it, and stored ages would need protecting and deleting. |
| Ask at every launch | iOS may show a sheet each time. |

## Consequences

- The App ID needs the Declared Age Range capability before a build can be signed.
- iOS decides where the request applies, so new states need no app update.
- The framework is weak-linked because the app supports iOS 17; the release check verifies it.
- An update that changes the age rating, features or data practices may need Apple's
  significant-change notice in these states. Check this for every release that does so.
- The request cannot be exercised in CI. Test it on a device with a sandbox Apple Account.
- Accounts (planned) must use the signal to refuse people under 13.
