# Security Policy

Security in SteadySet covers protection, privacy and data integrity. Rules: [`ENGINEERING.md` §4](ENGINEERING.md#4-security-protection-s-privacy-p-data-integrity-d).

## Reporting a vulnerability

Use GitHub's private vulnerability reporting (Security tab, then "Report a vulnerability").
Do not open a public issue. Reports are acknowledged within 7 days.

## Supported versions

Only the latest App Store release and `main` receive fixes.

## Threat model: the app today

Everything is stored on the device. There is no account, server or sync.

Assets: workout history, body weight, Health-derived data, the App Store Connect key.

| Threat | Mitigation | Rules |
|---|---|---|
| Someone gets a locked phone | iOS encrypts app files. The widget file stays locked until the first unlock after a restart. The database sets no protection class of its own and relies on the iOS default, which is the same | |
| Someone uses the phone while it is unlocked | Not mitigated: the app has no lock of its own and relies on the device passcode | |
| Someone reads an exported backup or CSV | Not encrypted. The app says so in Settings, and the person chooses where the file goes | P-04 |
| A crafted or damaged backup file | The whole file is decoded and validated before anything is saved. File size is not limited, so a very large file can use up memory | S-11, D-03 |
| Health data exfiltration | HealthKit is isolated in one package; Health data is not logged or sent | S-06, A-05 |
| Personal data in logs | Logs hold error messages, never workout or body data | S-08 |
| Tracking by third-party SDKs | No third-party analytics, ads or crash SDKs | P-02 |
| Data loss from a crash or a schema change | Writes for one action are saved together, deletes are soft, and the schema is versioned. There are no migrations yet; the first one needs a test | D-01, D-03, D-05 |
| Leaked App Store Connect key | Stored in a GitHub environment limited to `main`; the job that holds it does not build the project ([ADR 0008](docs/adr/0008-sign-and-upload-from-github-actions.md)) | S-05 |
| Malicious or hallucinated dependency | Native first, ADR per dependency, exact pins, Dependabot | A-09, S-10 |
| Destructive action by a human or AI agent | Ruleset blocks force-push; destructive ops need explicit approval | S-12, AI-05 |

## Threat model: planned with sync

None of this is built. These are the requirements sync must meet before it ships.

| Threat | Required mitigation | Rules |
|---|---|---|
| A user reads or edits another user's data through the API | RLS enabled and forced on every table, policies on `auth.uid()`, SQL tests for cross-user access | S-01, S-02, T-06 |
| Leaked privileged key | Only the publishable key in the client; `service_role` blocked by lint and gitleaks | S-03, S-05 |
| Token theft from device backup or logs | Keychain, `ThisDeviceOnly` | S-04, S-08 |
| Health data reaching the server | `Data/Sync` has no dependency on `Data/Health` | S-06, A-05 |
| Data loss from a sync bug | Idempotent upserts, persistent queue | D-02, D-04 |
| Invalid data written by a buggy or tampered client | Server-side `CHECK`, `NOT NULL` and foreign key constraints | D-06, S-11 |

## Free tooling in CI

gitleaks (secrets), SwiftLint custom rules (unsafe patterns, module boundaries),
`scripts/check-rls.sh` (RLS on every table, once there are migrations), Dependabot alerts + updates,
GitHub secret scanning and push protection (free on public repos).
