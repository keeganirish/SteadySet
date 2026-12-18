# CLAUDE.md

SteadySet: free iOS strength tracker. Swift 6 / SwiftUI, iOS 17+, SwiftData local-first,
Supabase Free for sync, MVVM, feature modules as local Swift packages.

**Read before writing code:** `ENGINEERING.md` (rules), `docs/patterns/` (canonical
examples), the ADRs in `docs/adr/` that touch your area.

## Non-negotiables

- Core values in order: security (protection, privacy, data integrity), maintainability, simplicity.
- $0 running cost. Flag anything that isn't free before designing around it.
- Do only the task asked. No extra features, files, refactors or dependencies.
- Search for an existing type/function before creating one. Delete what you replace.
- No `!`/`try!`/`as!`, no `print`, no empty `catch`, no `Date()`/`Calendar.current` in logic, no literal colours/sizes/URLs/strings.
- Comments explain why, never what. No placeholder text ("for simplicity", "in a real app").
- Writing (docs, commits, PRs, comments, UI copy): professional, direct, concise, informational, no emojis (ENGINEERING.md section 8). Run prose through the humanizer skill; use the apple-design skill for UI work.
- HealthKit only in `Data/Health`; Supabase only in `Data/Sync`; no `@Query`/`ModelContext` in features.
- Every Supabase table: RLS enabled + forced, policies on `auth.uid()`, SQL test.
- Verify APIs against current docs and the iOS 17 target. Never invent APIs or packages.
- Never claim it builds or tests pass without running it and showing output.
- Never disable a lint rule, skip a test or lower a coverage gate to get green.
- No destructive commands (DB reset, data-dropping migration, force-push) without explicit approval.

## Workflow

1. Branch `type/short-kebab` from `main`. Hosted Claude Code sessions use the `claude/…` branch they are assigned.
2. Commit each working step: `type(scope): imperative summary` (≤ 72 chars), ≤ ~150 lines.
3. Run `scripts/verify.sh` (lint, format, tests) before pushing.
4. Open a PR with the template filled; self-review against its checklist first.

## Commands

```sh
scripts/bootstrap.sh   # one-time: install hooks
scripts/verify.sh      # lint + format check + tests, same as CI
```
