/// A movement a template day calls for; the equipment tier picks the exercise.
enum Slot: CaseIterable, Sendable {
    case squat, hinge, singleLeg, horizontalPush, verticalPush, horizontalPull, verticalPull
    case hamstring, biceps, triceps, calves, core
    case jump, broadJump, swing

    /// The muscle the movement mainly trains.
    var muscle: MuscleGroup {
        switch self {
        case .squat, .singleLeg: .quadriceps
        case .hinge, .hamstring: .hamstrings
        case .horizontalPush: .chest
        case .verticalPush: .shoulders
        case .horizontalPull, .verticalPull: .back
        case .biceps: .biceps
        case .triceps: .triceps
        case .calves: .calves
        case .core: .core
        case .jump, .broadJump, .swing: .fullBody
        }
    }
}

/// Main lifts get the goal's heavier reps and longer rest; accessories the lighter ones.
enum SlotRole: Sendable {
    case main, accessory, power
}

/// One training day of a split, named generically ("Upper B") rather than after any program.
public enum ProgramDay: String, CaseIterable, Sendable {
    case fullBody, fullBodyA, fullBodyB, fullBodyC
    case upper, lower, upperA, lowerA, upperB, lowerB
    case push, pull, legs, pushA, pullA, legsA, pushB, pullB, legsB

    /// Days that train the legs first, where the athletic goal adds jumps.
    var isLowerDay: Bool {
        slots.first.map { [.squat, .hinge].contains($0.slot) } ?? false
    }

    /// The day's movements in the order performed, main lifts first.
    var slots: [(slot: Slot, role: SlotRole)] {
        switch self {
        case .fullBody:
            [
                (.squat, .main), (.horizontalPush, .main), (.horizontalPull, .main), (.hinge, .main),
                (.verticalPush, .accessory), (.core, .accessory),
            ]
        case .fullBodyA:
            [
                (.squat, .main), (.horizontalPush, .main), (.horizontalPull, .main),
                (.hamstring, .accessory), (.biceps, .accessory), (.core, .accessory),
            ]
        case .fullBodyB:
            [
                (.hinge, .main), (.verticalPush, .main), (.verticalPull, .main),
                (.horizontalPush, .accessory), (.singleLeg, .accessory), (.triceps, .accessory),
            ]
        case .fullBodyC:
            [
                (.squat, .main), (.horizontalPush, .main), (.verticalPull, .main),
                (.hamstring, .accessory), (.triceps, .accessory), (.calves, .accessory),
            ]
        case .upper, .upperA:
            [
                (.horizontalPush, .main), (.horizontalPull, .main), (.verticalPush, .accessory),
                (.verticalPull, .accessory), (.biceps, .accessory), (.triceps, .accessory),
            ]
        case .lower, .lowerA:
            [
                (.squat, .main), (.hinge, .accessory), (.singleLeg, .accessory),
                (.calves, .accessory), (.core, .accessory),
            ]
        case .upperB:
            [
                (.verticalPush, .main), (.verticalPull, .main), (.horizontalPush, .accessory),
                (.horizontalPull, .accessory), (.biceps, .accessory), (.triceps, .accessory),
            ]
        case .lowerB, .legs:
            [
                (.hinge, .main), (.squat, .accessory), (.singleLeg, .accessory),
                (.hamstring, .accessory), (.core, .accessory),
            ]
        case .push, .pushA:
            [
                (.horizontalPush, .main), (.verticalPush, .accessory), (.triceps, .accessory),
                (.core, .accessory),
            ]
        case .pull, .pullA:
            [
                (.horizontalPull, .main), (.verticalPull, .accessory), (.biceps, .accessory),
                (.core, .accessory),
            ]
        case .pushB: [(.verticalPush, .main), (.horizontalPush, .accessory), (.triceps, .accessory)]
        case .pullB: [(.verticalPull, .main), (.horizontalPull, .accessory), (.biceps, .accessory)]
        case .legsA: [(.squat, .main), (.hamstring, .accessory), (.singleLeg, .accessory), (.calves, .accessory)]
        case .legsB: [(.hinge, .main), (.squat, .accessory), (.singleLeg, .accessory), (.calves, .accessory)]
        }
    }

    /// Splits by number of training days: full body up to three, then upper/lower and
    /// push/pull/legs, so each major muscle is trained at least twice a week from two days on.
    private static let splits: [[Self]] = [
        [.fullBody],
        [.fullBodyA, .fullBodyB],
        [.fullBodyA, .fullBodyB, .fullBodyC],
        [.upperA, .lowerA, .upperB, .lowerB],
        [.upper, .lower, .push, .pull, .legs],
        [.pushA, .pullA, .legsA, .pushB, .pullB, .legsB],
    ]

    /// The split for `days` training days; more than six days reuse the six-day split.
    static func split(days: Int) -> [Self] {
        splits[min(max(days, 1), splits.count) - 1]
    }

    /// Other splits by number of training days, which saved routines may fit better. Each is a
    /// rotation repeated over the week. Full body stops at four days, since it trains everything
    /// each time.
    private static let alternatives: [[[Self]]] = [
        [],
        [[.fullBody], [.upper, .lower]],
        [[.fullBodyA, .fullBodyB], [.fullBody], [.upper, .lower], [.push, .pull, .legs]],
        [
            [.fullBodyA, .fullBodyB], [.fullBody], [.upper, .lower],
            [.push, .pull, .legs, .fullBody], [.push, .pull, .legs],
        ],
        [[.upper, .lower], [.push, .pull, .legs]],
        [[.upper, .lower], [.push, .pull, .legs]],
    ]

    /// Every split that suits `days` training days, one entry per day, the preset plan's first.
    static func splits(days: Int) -> [[Self]] {
        let others = alternatives[min(max(days, 1), alternatives.count) - 1]
        return ([split(days: days)] + others).map { rotation in
            (0..<days).map { rotation[$0 % rotation.count] }
        }
    }
}
