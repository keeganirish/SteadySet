# TestFlight uploads

`.github/workflows/testflight.yml` builds, signs and uploads a build from GitHub's macOS
runners. No Mac is needed. The design is in
[ADR 0008](../adr/0008-sign-and-upload-from-github-actions.md).

## Upload a build

1. For a new version, change `MARKETING_VERSION` in `App/Config/Shared.xcconfig` through a pull
   request. Another build of the same version needs no change.
2. Run the TestFlight workflow on `main` (Actions, TestFlight, Run workflow), or
   `gh api -X POST repos/OWNER/REPO/actions/workflows/testflight.yml/dispatches -f ref=main`.
3. The build appears in App Store Connect under TestFlight once Apple has processed it.

The build number is the workflow's run number and attempt, such as `42.1`. If an upload fails
after Apple has accepted the build, start a new run; a re-run reuses the build number.

## One-time setup

In the Apple Developer account:

| Item | Value |
|---|---|
| App Group | `group.com.keeganirish.steadyset` |
| App ID for the app | `com.keeganirish.steadyset`, with App Groups (the group above), HealthKit, Declared Age Range and Associated Domains |
| App ID for the widgets | `com.keeganirish.steadyset.widgets`, with App Groups (the group above) |

In App Store Connect: an app record for `com.keeganirish.steadyset`, and a team API key with the
Admin role.

In the GitHub repository settings, create an environment named `testflight` before the first
run, and limit its deployment branches to `main`. Then add:

| Name | Kind | Value |
|---|---|---|
| `ASC_KEY_P8` | Secret in the `testflight` environment | Full text of the downloaded `.p8` file |
| `ASC_KEY_ID` | Secret in the `testflight` environment | The key's ID |
| `ASC_ISSUER_ID` | Secret in the `testflight` environment | Issuer ID shown above the list of team keys |
| `APPLE_TEAM_ID` | Variable in the `testflight` environment | Team ID from the account's membership details |

Never add the three secrets as repository secrets: workflows on any branch can read those.

## What pull requests check

A pull request that changes release settings runs the `archive` job. It builds the Release
archive for devices and runs `scripts/check-release-app.sh`, which checks bundle IDs, versions,
the encryption declaration, the privacy manifest and entitlements. Signing and upload need the
key, so they run only from `main`.
