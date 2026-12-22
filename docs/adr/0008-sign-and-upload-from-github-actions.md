# 0008. Sign and upload builds from GitHub Actions with cloud signing

- Status: proposed
- Date: 2026-12-22

## Context

TestFlight needs a build signed for App Store distribution. The owner has no Mac, so the
build, the signature and the upload all have to run on GitHub's macOS runners, which are free
for this public repository. Anyone can open a pull request, so signing credentials must stay
out of reach of code that has not been merged.

## Decision

`testflight.yml` has two jobs. `archive` generates the project and builds the Release archive
with an ad hoc signature, and has no credentials. `upload` runs only for a manual run on
`main`, takes that archive, and has `xcodebuild` sign it with Apple's cloud-managed
distribution certificate before sending it to App Store Connect. The App Store Connect API key
is stored in the `testflight` GitHub environment, which accepts deployments only from `main`.
The job that holds the key never builds the project or runs a third-party tool. The build
number is the workflow's run number and attempt; the version is `MARKETING_VERSION`.

## Alternatives considered

| Option | Why not |
|---|---|
| Distribution certificate and provisioning profiles stored as secrets | A private key and two profiles to create without a Mac, keep as secrets, and renew every year. |
| fastlane match | The same certificate to look after, plus a Ruby dependency and a second private repository. |
| Xcode Cloud | Setting up the first workflow needs Xcode on a Mac. |
| Upload on every merge to `main` | Testers would get builds nobody chose to release. |

## Consequences

- There is no certificate file to renew or leak; Apple holds the private key.
- Cloud signing with an API key needs the Admin role. Developers report that lower roles fail
  ([Apple forum thread](https://developer.apple.com/forums/thread/698117)). A leaked key could
  change the whole App Store Connect account, which is why it is isolated as described above.
  If a leak is suspected, revoke the key in App Store Connect.
- Someone who can merge to `main` can change what runs with the key. Adding a required
  reviewer to the environment would close that gap at the cost of one approval per upload.
- Renaming `testflight.yml` can restart GitHub's run numbers, and App Store Connect rejects a
  build number that is not higher than the last one for the same version.
