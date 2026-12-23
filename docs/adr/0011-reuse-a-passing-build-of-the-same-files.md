# 0011. Reuse a passing build of the same files

- Status: accepted
- Date: 2026-12-23

## Context

`build-test` takes about an hour on GitHub's free Intel runners. The ruleset requires a PR to be up
to date with `main`, so each merge makes the next PR in a stack run again, even when its files are
the same as in its last run. Thirty stacked PRs would take over a day, one build after another,
while four of the five free runners sit idle.

## Decision

When every step of `build-test` passes, the job uploads a small artifact named after Git's tree hash
of the files it tested. On a later PR run, `detect` looks for an artifact with the hash of the files
in that run and, if one exists, `build-test` is skipped. The hash covers every tracked file, so the
code, tests, scripts and workflow are identical to the ones that passed. Every version that merges
still has a full passing build. The builds of a stack can now run at the same time.

## Alternatives considered

| Option | Why not |
|---|---|
| Stop requiring up-to-date branches | Two PRs that pass alone can break `main` together. |
| Build only the top of a stack | A lower PR could merge without a passing build of its own. |
| GitHub's merge queue | It isn't offered for public repositories owned by a personal account. |
| `actions/cache` | A PR can't read a cache saved by another PR. |

## Consequences

- A lookup that fails or returns something unreadable counts as no match, so the build runs.
- Artifacts from forks are ignored. Someone with write access could still upload a false record, as
  they could already edit the workflow in their PR.
- Records expire after three days, because GitHub updates the runner's Xcode and simulators.
- Pushes to `main` ignore the records and always build in full.
- A skipped `build-test` has no screenshots. They are in the run that built the files.
