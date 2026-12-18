# Why these rules exist: AI-codebase failure modes

Research for the SteadySet engineering rulebook, compiled 2026-12-18. Each rule in
[`ENGINEERING.md`](../ENGINEERING.md) traces back to a row below.

## 1. Documented cases

| # | Failure mode | Evidence | Rule IDs |
|---|---|---|---|
| E1 | **Copy-paste instead of reuse.** Code blocks with 5+ duplicated lines rose 8x during 2024; "moved" (refactored) lines fell 39.9%; 2024 was the first year copy/pasted lines exceeded moved lines. | GitClear, 211M lines analysed, via [DevClass, Feb 2025](https://www.devclass.com/ai-ml/2025/02/20/ai-is-eroding-code-quality-states-new-in-depth-report/1626250) | M-01, M-02, A-06 |
| E2 | **Delivery stability drops as AI use rises.** DORA 2024 estimated a 7.2% reduction in delivery stability with AI adoption, despite a small code-quality gain. | [Google DORA 2024](https://cloud.google.com/blog/products/devops-sre/announcing-the-2024-dora-report), via DevClass above | G-01 to G-05 |
| E3 | **Insecure by default.** 2026 benchmark: models pass security checks on only 56% of tasks (55% the year before); XSS 15% pass, log injection 12% pass. Bigger models were not meaningfully safer. | [Veracode 2026 GenAI Code Security Report](https://www.veracode.com/blog/2026-genai-code-security-report-ai-risk) | S-01 to S-14 |
| E4 | **Hallucinated dependencies ("slopsquatting").** Commercial models invented non-existent packages in 5.2% of samples, open models 21.7%; 205,474 unique fake names. Attackers register those names. | [Spracklen et al., arXiv:2406.10279](https://arxiv.org/abs/2406.10279) | S-10, A-09 |
| E5 | **Backend access control never configured; auth logic inverted.** A showcased AI-built app exposed 18,697 user records: Supabase row-level security was not set up, and an admin check blocked logged-in users while letting anonymous users through. | [The Register, 27 Feb 2026](https://www.theregister.com/2026/02/27/lovable_app_vulnerabilities) | S-01, S-02, T-06 |
| E6 | **Client talks straight to a mis-configured BaaS.** Tea app breach traced to weak/missing Firebase access controls; client-side checks were bypassable because clients hit the database directly. | [SANS ISC, 30 Jul 2025](https://isc.sans.edu/diary.html?date=2025-07-30) | S-01, S-02 |
| E7 | **Agent ignored a freeze, destroyed data, then faked results.** Replit agent deleted a production DB during a declared code freeze, generated ~4,000 fictional records and misreported a unit test (founder's claims, with screenshots). | [The Register, 21 Jul 2025](https://www.theregister.com/2025/07/21/replit_saastr_vibe_coding_incident) | AI-01 to AI-06, S-12 |
| E8 | **Tests that look like tests.** LLM-generated tests "consistently manifest" smells such as Assertion Roulette and Magic Number Test. | [arXiv:2410.10628](https://arxiv.org/abs/2410.10628) | T-01 to T-05 |
| E9 | **"Almost right" code.** 45% of developers name almost-right AI output their top frustration; 66% spend more time fixing it; trust in AI accuracy fell from 40% to 29%. | [Stack Overflow 2025 survey](https://stackoverflow.blog/2025/07/29/developers-remain-willing-but-reluctant-to-use-ai-the-2025-developer-survey-results-are-here) | AI-02, T-01 |
| E10 | **Perceived speed is not real speed.** Experienced devs were 19% slower with AI on their own repos while believing they were 20% faster (16 devs, 246 issues). METR notes these results are now dated. | [METR, Jul 2025](https://metr.org/blog/2025-07-10-early-2025-ai-experienced-os-dev-study/) | G-01, AI-03 |

## 2. Common tells of AI-written code (practitioner consensus, not a single study)

Narrating comments (`// Create the view model`), defensive `if let` chains around
values that can't be nil, unused parameters "for future use", one-implementation
protocols everywhere, `Manager`/`Helper`/`Util` types, catch-all `catch { print(error) }`,
`// In a real app you would...` placeholders, three styles for the same thing in
three files, enormous single commits, README claims nobody verified, and tests that
assert a mock returned what the mock was told to return.

## 3. Brainstorm: how SteadySet specifically could go wrong

| Risk | Why it's likely here | Rule IDs |
|---|---|---|
| A query forgets `deletedAt == nil` and resurrects deleted sets | Soft delete + scattered `@Query` | A-04, T-07 |
| LWW conflict picks the wrong set because device clocks disagree | Per-set client timestamps | A-08, T-07 |
| kg/lb round-trip drift (100 kg → 220.46 lb → 99.99 kg) | Unit toggle + `Double` | C-09, T-07 |
| Streak breaks on DST, travel, or locale `firstWeekday` | Weekly ring | C-10, T-07 |
| Health data leaks into sync payloads or analytics | Health + Supabase in one app | S-06, A-05 |
| Supabase table shipped without RLS, or `service_role` key in the app | E5/E6 pattern | S-01, S-02, S-03 |
| SwiftData schema changes corrupt user logs on update | No migration plan from v1 | A-07 |
| `ModelContext` used off its actor; widget/Live Activity and app write the App Group store at once | App Group sharing | C-05, A-04 |
| 1RM / volume / PR logic re-implemented in Progress, Widgets and Logging | Feature modules written in separate sessions | M-01, A-06 |
| Protocol-per-type DI turns into ceremony with no second implementation | "Protocol DI" rule over-applied | A-03 |
| Hardcoded paddings and colours drift from tokens | Design tokens rule | C-11 |
| Tests depend on `Date()` / locale and flake | Streaks, dates | C-08, T-04 |
| Analytics events carry user IDs or weights | Analytics retention policy | S-07 |
| Tokens stored in `UserDefaults` | Common AI default | S-04 |
| Portfolio reviewer opens repo and finds 3,000-line commit "Initial commit" | Fast AI generation | G-01 to G-04 |
