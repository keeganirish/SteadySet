## What and why

<!-- One or two sentences. Link the issue: Closes #123 -->

## How to verify

<!-- Steps a reviewer can follow, and what they should see. Screenshots or a screen recording for UI changes (light + dark, largest Dynamic Type). -->

## Checklist

Tick every box or explain why it doesn't apply. Rule IDs refer to ENGINEERING.md.

### Scope
- [ ] One purpose, under 400 changed lines; unrelated changes are in another PR (G-04, M-04)
- [ ] Each commit is one logical step with a Conventional Commit message (G-01, G-02)
- [ ] Searched for existing code before adding types or functions; nothing is duplicated (M-01)
- [ ] Anything this replaces is deleted; no unused code, parameters or options (M-02)

### Code
- [ ] Follows the canonical pattern in `docs/patterns/` (M-03)
- [ ] No literal colours, sizes, strings, URLs or config values (C-11 to C-13)
- [ ] Comments explain why, not what; no placeholder text (C-15, C-16)
- [ ] Prose is direct and concise, with no emojis (W-01 to W-03)
- [ ] Errors are handled or mapped, never swallowed (C-03, A-10)
- [ ] Accessibility: labels, traits, Dynamic Type checked (C-18)

### Security, privacy, data integrity
- [ ] No new data leaves the device, or `docs/data-inventory.md` and the privacy manifest are updated (P-01, S-14)
- [ ] Health data stays in `Data/Health` and is never logged or synced (S-06)
- [ ] New tables have RLS enabled + forced, `auth.uid()` policies and SQL tests (S-01, T-06)
- [ ] Schema change has a new version and a migration test; no data can be lost (A-07, D-05)
- [ ] Deletes are soft; sync writes are idempotent upserts (D-01, D-02)
- [ ] No secrets, tokens or personal data in code, logs or fixtures (S-04, S-05, S-08)
- [ ] New dependency? ADR added, verified real, pinned exactly (A-09, S-10)
- [ ] Code, text, images and sounds are original, or their license allows this use and is credited (AI-12)
- [ ] Privacy policy, in-app Privacy screen and App Store answers still match what the app does (S-14)

### Tests
- [ ] New logic has tests that would fail if the logic broke (T-01)
- [ ] Bug fix starts with a failing test (T-05)
- [ ] Tests are deterministic: injected clock, calendar, locale (T-04)
- [ ] `scripts/verify.sh` ran locally and passed

## Decisions

<!-- Link the ADR for any significant decision. Add one line for the Decisions Made list. -->
