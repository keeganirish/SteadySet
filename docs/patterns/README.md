# Canonical patterns (M-03)

The file to copy for each kind of code. Follow it, not a neighbour. An ADR is needed to change
which file is canonical.

| Pattern | Copy from |
|---|---|
| ViewModel (`@Observable @MainActor final class`) | [`RoutineListModel.swift`](../../Packages/Features/Routines/Sources/RoutinesViewModels/RoutineListModel.swift) |
| Repository (soft delete, `ModelActor`, typed errors) | [`WorkoutRepository.swift`](../../Packages/Data/Persistence/Sources/Persistence/WorkoutRepository.swift) |
| Typed error for a layer | [`PersistenceError.swift`](../../Packages/Data/Persistence/Sources/Persistence/PersistenceError.swift) |
| SwiftUI view with tokens and accessibility | [`StreakCard.swift`](../../Packages/Features/Dashboard/Sources/Dashboard/StreakCard.swift) |
| Unit test (Swift Testing, injected calendar and dates) | [`DailyStreakTests.swift`](../../Packages/Domain/Tests/DomainTests/Streaks/DailyStreakTests.swift) |
| Versioned SwiftData schema | [`SchemaV1.swift`](../../Packages/Data/Persistence/Sources/Persistence/SchemaV1.swift) |

The first schema migration and the first Supabase table each add a row here in the same PR.
