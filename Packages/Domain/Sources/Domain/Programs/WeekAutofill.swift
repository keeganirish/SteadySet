import Foundation

/// One training day of a proposed week.
public struct AutofilledDay: Equatable, Sendable {
    /// A saved routine chosen for a day.
    public struct Match: Equatable, Sendable {
        /// The ``Routine`` to do.
        public let routineID: UUID
        /// Whether its sets and reps are close to what a preset plan uses for the person's goal.
        public let fitsGoal: Bool
    }

    /// When it's done.
    public let weekday: Weekday
    /// The kind of workout the split calls for.
    public let day: ProgramDay
    /// The routine that fills it; `nil` when no saved routine trains the right muscles.
    public let match: Match?
}

/// Builds a week from saved routines: compares the splits that suit the number of training days
/// and keeps the one the routines fill best. The same routines and answers always give the same
/// week, and nothing is saved here.
public enum WeekAutofill {
    /// The least muscle overlap a routine needs for a day. An upper-body routine overlaps a push
    /// or pull day by half, so this keeps it off both.
    private static let minimumOverlap = 0.6
    /// Muscles decide the choice; the goal separates routines that train much the same ones.
    private static let muscleWeight = 0.85
    /// Taken off for each day a routine already fills, so similar routines take turns.
    private static let repeatPenalty = 0.1
    /// Goal fit from which a routine is described as matching the goal.
    private static let goalFitThreshold = 0.75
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
                Candidate(
                    id: routine.id,
                    muscles: MuscleShares(routine.exercises, in: catalog),
                    goalFit: profile.goalFit(of: routine.exercises)
                )
            }
        let weeks = ProgramDay.splits(days: weekdays.count).map { fill($0, from: candidates) }
        guard let first = weeks.first else { return [] }
        // Only a strictly better week replaces an earlier one, so ties keep the preferred split.
        let best = weeks.dropFirst().reduce(first) { rank($0).lexicographicallyPrecedes(rank($1)) ? $1 : $0 }
        return zip(weekdays, spreadOut(best, over: weekdays)).map { weekday, slot in
            AutofilledDay(
                weekday: weekday,
                day: slot.day,
                match: slot.choice.map { .init(routineID: $0.id, fitsGoal: $0.goalFit >= goalFitThreshold) }
            )
        }
    }

    private struct Candidate {
        let id: UUID
        let muscles: MuscleShares
        let goalFit: Double

        /// How well it suits `day`; `nil` when it trains the wrong muscles.
        func score(for day: MuscleShares) -> Double? {
            let overlap = muscles.overlap(with: day)
            guard overlap >= minimumOverlap else { return nil }
            return overlap * muscleWeight + goalFit * (1 - muscleWeight)
        }
    }

    private struct FilledDay {
        let day: ProgramDay
        var choice: Candidate?
        var score = 0.0

        var trained: Set<MuscleGroup> { (choice?.muscles ?? MuscleShares(day)).trained }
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
        let filled = week.filter { $0.choice != nil }
        let trainedTwice = majorMuscles.filter { muscle in
            filled.filter { $0.trained.contains(muscle) }.count > 1
        }
        return [Double(filled.count), Double(trainedTwice.count), filled.reduce(0) { $0 + $1.score }]
    }

    /// `week` in the order that trains the fewest muscles on back-to-back days, staying as close
    /// to the split's own order as that allows.
    private static func spreadOut(_ week: [FilledDay], over weekdays: [Weekday]) -> [FilledDay] {
        let shared = week.map { first in week.map { first.trained.intersection($0.trained).count } }
        let backToBack = weekdays.indices.compactMap { index -> (Int, Int)? in
            weekdays.firstIndex(of: weekdays[index].next).map { (index, $0) }
        }
        func strain(_ order: [Int]) -> Int {
            backToBack.reduce(0) { $0 + shared[order[$1.0]][order[$1.1]] }
        }
        // At most seven days, so trying every order is at most 5,040 short sums.
        let orders = orderings(of: Array(week.indices))
        let best = orders.min { strain($0) < strain($1) } ?? Array(week.indices)
        return best.map { week[$0] }
    }

    /// Every ordering of `items`, starting with the one given.
    private static func orderings(of items: [Int]) -> [[Int]] {
        guard !items.isEmpty else { return [[]] }
        return items.flatMap { first in
            orderings(of: items.filter { $0 != first }).map { [first] + $0 }
        }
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
