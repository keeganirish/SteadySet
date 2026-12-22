# Security Policy

Security in SteadySet covers protection, privacy and data integrity. Rules: [`ENGINEERING.md` §4](ENGINEERING.md#4-security-protection-s-privacy-p-data-integrity-d).

## Reporting a vulnerability

Use GitHub's private vulnerability reporting (Security tab, then "Report a vulnerability").
Do not open a public issue. Reports are acknowledged within 7 days.

## Supported versions

Only the latest App Store release and `main` receive fixes.

## Threat model (summary)

Assets: workout history, body metrics, account email / Apple ID relay address,
auth tokens, Health-derived data (never leaves the device).

| Threat | Mitigation | Rules |
|---|---|---|
| A user reads or edits another user's data through the API | RLS enabled + forced on every table, policies on `auth.uid()`, SQL tests for cross-user access | S-01, S-02, T-06 |
| Leaked privileged key | Only publishable key in client; `service_role` blocked by lint + gitleaks | S-03, S-05 |
| Leaked App Store Connect key | Stored in a GitHub environment limited to `main`; the job that holds it does not build the project ([ADR 0008](docs/adr/0008-sign-and-upload-from-github-actions.md)) | S-05 |
| Token theft from device backup or logs | Keychain, `ThisDeviceOnly`; logs redact user values | S-04, S-08 |
| Health data exfiltration | HealthKit isolated in one package with no path to Sync; not logged or sent | S-06, A-05 |
| Tracking by third-party SDKs | No third-party analytics/ads/crash SDKs | P-02 |
| Malicious or hallucinated dependency | Native first, ADR per dependency, exact pins, Dependabot | A-09, S-10 |
| Data loss from bad migration or sync bug | Versioned schemas + migration tests, idempotent upserts, soft delete, persistent queue | D-01 to D-06 |
| Invalid data written by a buggy or tampered client | Server-side `CHECK`/`NOT NULL`/FK constraints | D-06, S-11 |
| Destructive action by a human or AI agent | Ruleset blocks force-push; destructive ops need explicit approval | S-12, AI-05 |

## Free tooling in CI

gitleaks (secrets), SwiftLint custom rules (unsafe patterns, module boundaries),
`scripts/check-rls.sh` (RLS on every table), Dependabot alerts + updates,
GitHub secret scanning and push protection (free on public repos).
