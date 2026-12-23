import Foundation

/// One training day of a proposed week.
public struct AutofilledDay: Equatable, Sendable {
    /// When it's done.
    public let weekday: Weekday
    /// The kind of workout the split calls for.
    public let day: ProgramDay
    /// The ``Routine`` that fills it; `nil` when no saved routine trains the right muscles.
    public let routineID: UUID?
}

/// Builds a week from saved routines: compares the splits that suit the number of training days
/// and keeps the one the routines fill best. The same routines and answers always give the same
/// week, and nothing is saved here.
public enum WeekAutofill {
    /// The least muscle overlap a routine needs for a day. An upper-body routine overlaps a push
    /// or pull day by half, so this keeps it off both.
    private static let minimumOverlap = 0.6
    /// Taken off for each day a routine already fills, so similar routines take turns.
    private static let repeatPenalty = 0.1
    /// The muscles a week should train at least twice.
    private static let majorMuscles: Set<MuscleGroup> = [.chest, .back, .quadriceps, .hamstrings]

    /// The proposed week, one entry per weekday in `profile`, in calendar order. Routines that
    /// need something outside `equipment` are left out.
    public static func week(
        from routines: [Routine],
        for profile: TrainingProfile,
        equipment: Set<Equipment>,
        catalog: ExerciseCatalog
    ) -> [AutofilledDay] {
        let weekdays = profile.weekdays.sorted { $0.rawValue < $1.rawValue }
        guard !weekdays.isEmpty else { return [] }
        let candidates =
            routines
            .filter { canDo($0.exercises, with: equipment, catalog) }
            .map { routine in
                Candidate(id: routine.id, muscles: MuscleShares(routine.exercises, in: catalog))
            }
        let weeks = ProgramDay.splits(days: weekdays.count).map { fill($0, from: candidates) }
        guard let first = weeks.first else { return [] }
        // Only a strictly better week replaces an earlier one, so ties keep the preferred split.
        let best = weeks.dropFirst().reduce(first) { rank($0).lexicographicallyPrecedes(rank($1)) ? $1 : $0 }
        return zip(weekdays, best).map { weekday, slot in
            AutofilledDay(weekday: weekday, day: slot.day, routineID: slot.choice?.id)
        }
    }

    private struct Candidate {
        let id: UUID
        let muscles: MuscleShares

        /// How well it suits `day`; `nil` when it trains the wrong muscles.
        func score(for day: MuscleShares) -> Double? {
            let overlap = muscles.overlap(with: day)
            return overlap >= minimumOverlap ? overlap : nil
        }
    }

    private struct FilledDay {
        let day: ProgramDay
        var choice: Candidate?
        var score = 0.0
    }

    /// A routine that could fill one day of a split.
    private struct Pairing {
        let index: Int
        let candidate: Candidate
        let score: Double
    }

    /// Fills `split` one day at a time, always taking the best remaining pairing.
    private static func fill(_ split: [ProgramDay], from candidates: [Candidate]) -> [FilledDay] {
        var week = split.map { FilledDay(day: $0) }
        let pairings = split.enumerated().flatMap { index, day in
            let wanted = MuscleShares(day)
            return candidates.compactMap { candidate in
                candidate.score(for: wanted).map { Pairing(index: index, candidate: candidate, score: $0) }
            }
        }
        var uses: [UUID: Int] = [:]
        for _ in split {
            var best: Pairing?
            var bestScore = -Double.infinity
            for pairing in pairings where week[pairing.index].choice == nil {
                let score = pairing.score - Double(uses[pairing.candidate.id, default: 0]) * repeatPenalty
                if score > bestScore { (best, bestScore) = (pairing, score) }
            }
            guard let best else { break }
            week[best.index].choice = best.candidate
            week[best.index].score = best.score
            uses[best.candidate.id, default: 0] += 1
        }
        return week
    }

    /// Ranks weeks by days filled, then major muscles trained twice, then how well routines fit.
    private static func rank(_ week: [FilledDay]) -> [Double] {
        let filled = week.compactMap(\.choice)
        let trainedTwice = majorMuscles.filter { muscle in
            filled.filter { $0.muscles.trained.contains(muscle) }.count > 1
        }
        return [Double(filled.count), Double(trainedTwice.count), week.reduce(0) { $0 + $1.score }]
    }

    /// Whether `equipment` covers every exercise. Bodyweight exercises can be done anywhere.
    private static func canDo(
        _ exercises: [RoutineExercise],
        with equipment: Set<Equipment>,
        _ catalog: ExerciseCatalog
    ) -> Bool {
        exercises.compactMap { catalog[$0.exerciseID]?.equipment }
            .allSatisfy { $0 == .bodyweight || equipment.contains($0) }
    }
}
