# Canonical patterns (M-03)

One reference implementation per kind of thing. New code copies these, not a neighbour.
Each is added with the first real instance (build stage 4), reviewed, then frozen until an ADR changes it.

| Pattern | File (added with first feature) |
|---|---|
| ViewModel (`@Observable @MainActor final class`) | `view-model.md` |
| Repository (soft delete, `ModelActor`, typed errors) | `repository.md` |
| Domain error and user-facing mapping | `errors.md` |
| SwiftUI view with tokens + accessibility | `view.md` |
| Unit test (Swift Testing, injected clock) | `test.md` |
| SwiftData schema version + migration test | `migration.md` |
| Supabase migration + RLS + SQL test | `supabase-table.md` |
