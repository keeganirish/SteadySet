# Contributing

[`ENGINEERING.md`](ENGINEERING.md) holds the rules. This file covers setup and workflow.

## First-time setup

```sh
bash scripts/bootstrap.sh                  # installs git hooks from .githooks/
brew install xcodegen swiftlint gitleaks periphery  # xcodegen required; the rest also run in CI
xcodegen generate                          # creates SteadySet.xcodeproj from project.yml
```

`swift format` ships with Xcode 16 and later.

## Repository settings (once, by the owner)

1. Make the repository public. On GitHub Free, rulesets (protected `main`) only work on
   public repos, and standard Actions runners are free there. Private would need GitHub Pro
   or would burn the $12/month credit at $0.062 per macOS minute.
2. Apply the ruleset: Settings → Rules → Rulesets → New → Import
   `.github/rulesets/main.json`, or
   `gh api -X POST repos/OWNER/REPO/rulesets --input .github/rulesets/main.json`.
3. Settings → General → Pull Requests: allow **rebase merging only**; enable
   "Automatically delete head branches".
4. Settings → Code security: enable Dependabot alerts, secret scanning, push protection,
   and private vulnerability reporting.
5. Create labels: `type:feature type:bug type:deps type:ci type:docs`,
   `area:logging area:routines area:progress area:health area:settings area:sync`,
   `priority:high priority:low`.

## Workflow

1. Open an issue for anything bigger than a one-line fix (G-08).
2. Branch from `main`: `type/short-kebab` → `feat/log-set-entry`, `fix/streak-dst-boundary` (G-03).
3. Commit small and often (G-01): commit each step once it works and tests pass. If the
   message needs "and", split the commit.
4. Write Conventional Commits (G-02):

   ```
   feat(logging): add rest timer to set row
   fix(progress): count week from locale's first weekday
   refactor(persistence): move soft-delete filter into repository
   test(domain): cover kg/lb round-trip at plate boundaries
   ```

   Subject: lowercase, imperative ("add", not "added"), ≤ 72 chars, no period.
   Body (optional): why, not what. Breaking change: `feat(sync)!: …` plus a `BREAKING CHANGE:` footer.

5. Run `scripts/verify.sh` before pushing. It runs the same checks as CI.
6. Open a PR (≤ 400 lines), fill in the template, and review the diff as if someone else wrote it.
7. Merge with rebase once checks are green and conversations are resolved. The branch is
   deleted automatically. Commits land on `main` unchanged, so each message must stand on its own.

## Licensing of contributions

By opening a pull request you confirm that you wrote the change or have the right to submit it,
and that you license it under the repository's [MIT License](LICENSE). Name the source and
license of anything adapted from elsewhere. GPL, AGPL and LGPL code cannot be accepted.

## Example commit sequence for "log a set"

```
feat(domain): add WorkoutSet value type with gram-based weight
test(domain): cover set validation for reps and weight ranges
feat(persistence): add SetRepository with soft delete
test(persistence): cover deleted sets hidden from queries
feat(logging): add SetRowViewModel
feat(logging): add SetRow view using design tokens
feat(logging): add String Catalog entries for set row
```

Avoid single large commits such as a 3,000-line `Initial commit`, and vague messages such as `wip`, `fix` or `updates`.

## Releases

From the first App Store release, tag `vMAJOR.MINOR.PATCH` on `main` and keep `CHANGELOG.md`, grouped by
commit type (G-07).
TestFlight builds: [`docs/release/testflight.md`](docs/release/testflight.md).
