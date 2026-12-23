# 0003. Generate the Xcode project with XcodeGen

- Status: accepted
- Date: 2026-12-18

## Context

The app needs an Xcode project for its targets (app, UI tests, later widgets), but the owner
develops on Windows without a Mac, and most changes are written in sessions with no Xcode at
all. A hand-edited `project.pbxproj` can't be written or reviewed reliably without Xcode: it's
thousands of lines of object IDs, and merge conflicts in it are a known time sink. CI must
build, test and preview the app on macOS runners from whatever is in the repo.

## Decision

Describe the project in `project.yml` and generate `SteadySet.xcodeproj` with
[XcodeGen](https://github.com/yonaskolb/XcodeGen) (MIT), pinned to an exact release whose
checksum CI verifies (`ci.env`). The generated project is git-ignored. Build settings live in
`App/Config/*.xcconfig` (C-13), not in the spec or the project. Feature code stays in Swift
packages; the app target is the composition root.

## Alternatives considered

| Option | Why not |
|---|---|
| Commit a hand-maintained `.xcodeproj` | Needs Xcode to edit safely; unreadable diffs; conflicts. |
| Tuist | More capable, but a larger tool with its own manifest language and cache; more than two targets need. |
| Pure SwiftPM, no project | Can't produce an iOS app bundle, UI tests, widgets or entitlements. |

## Consequences

- Anyone with a Mac runs `xcodegen generate` after pulling; CI does it on every run.
- `project.yml` diffs are small and reviewable, and adding a target is a few lines.
- It's a build tool, not a runtime dependency: nothing ships in the app, and it costs $0.
- If XcodeGen stopped being maintained, a one-time `xcodegen generate` and committing the
  result would leave a normal Xcode project behind.
