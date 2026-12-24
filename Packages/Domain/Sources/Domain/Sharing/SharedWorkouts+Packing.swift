import Foundation

/// The byte layout inside a workout link (ADR 0010). The web page reads the same layout.
enum LinkFormat {
    static let version = 1
    /// One for each day of the week.
    static let maximumRoutines = 7
    static let maximumExercises = 40
    /// Marks a custom exercise; built-ins are their library position plus one.
    static let customMovement = 0
    /// Marks a missing rest; others are their seconds plus one.
    static let noRest = 0

    // Links store positions in these lists. Append new cases; reordering changes what old links mean.
    static let muscleGroups: [MuscleGroup] = [
        .chest, .back, .shoulders, .biceps, .triceps, .forearms, .core, .quadriceps, .hamstrings,
        .glutes, .calves, .fullBody,
    ]
    static let equipment: [Equipment] = [
        .barbell, .dumbbell, .kettlebell, .machine, .cable, .resistanceBand, .pullUpBar, .bench, .bodyweight,
    ]
}

extension SharedWorkouts {
    /// These workouts as bytes. Throws `.tooLong` for more routines than a link holds, and
    /// `.notShareable` for other content a receiver would refuse.
    func packed() throws(WorkoutLinkError) -> [UInt8] {
        guard routines.count <= LinkFormat.maximumRoutines else { throw .tooLong }
        guard Self.hasAllowedCounts(routines) else { throw .notShareable }
        do { try validate() } catch { throw .notShareable }
        var writer = ByteWriter()
        writer.append(LinkFormat.version)
        writer.append(routines.count)
        for routine in routines {
            writer.append(routine.name)
            writer.append(routine.weekdays.reduce(into: 0) { $0 |= 1 << ($1.rawValue - 1) })
            writer.append(routine.exercises.count)
            for exercise in routine.exercises {
                try exercise.pack(into: &writer)
            }
        }
        return writer.bytes
    }

    /// Reads bytes from a link. Nothing about them is trusted: every value is checked, and one
    /// bad value rejects them all.
    init(packed bytes: [UInt8]) throws(WorkoutLinkError) {
        var reader = ByteReader(bytes)
        guard try reader.number() == LinkFormat.version else { throw .newerVersion }
        let routines = try reader.list(upTo: LinkFormat.maximumRoutines) { reader throws(WorkoutLinkError) in
            try SharedRoutine(from: &reader)
        }
        guard reader.isAtEnd, Self.hasAllowedCounts(routines) else { throw .unreadable }
        self.init(routines: routines)
        do { try validate() } catch { throw .unreadable }
    }

    private static func hasAllowedCounts(_ routines: [SharedRoutine]) -> Bool {
        (1...LinkFormat.maximumRoutines).contains(routines.count)
            && routines.allSatisfy { (1...LinkFormat.maximumExercises).contains($0.exercises.count) }
    }
}

extension SharedRoutine {
    init(from reader: inout ByteReader) throws(WorkoutLinkError) {
        let name = try reader.text()
        let mask = try reader.number()
        let days = Weekday.allCases.filter { mask & (1 << ($0.rawValue - 1)) != 0 }
        guard mask < 1 << Weekday.allCases.count else { throw .unreadable }
        self.init(
            name: name,
            weekdays: Set(days),
            exercises: try reader.list(upTo: LinkFormat.maximumExercises) { reader throws(WorkoutLinkError) in
                try SharedExercise(from: &reader)
            }
        )
    }
}

extension SharedExercise {
    func pack(into writer: inout ByteWriter) throws(WorkoutLinkError) {
        switch movement {
        case .builtIn(let id):
            guard let position = ExerciseLibrary.position(of: id) else { throw .notShareable }
            writer.append(position + 1)
        case .custom(let custom):
            guard let muscle = LinkFormat.muscleGroups.firstIndex(of: custom.muscleGroup),
                let equipment = LinkFormat.equipment.firstIndex(of: custom.equipment)
            else { throw .notShareable }
            writer.append(LinkFormat.customMovement)
            writer.append(custom.name)
            writer.append(muscle)
            writer.append(equipment)
        }
        writer.append(targetSets)
        writer.append(repRange.lowerBound)
        writer.append(repRange.upperBound - repRange.lowerBound)
        writer.append(rest.map { Int($0.components.seconds) + 1 } ?? LinkFormat.noRest)
    }

    init(from reader: inout ByteReader) throws(WorkoutLinkError) {
        let movement = try SharedMovement(from: &reader)
        let sets = try reader.number()
        let lowest = try reader.number()
        // Stored as a span, so no input can produce a range that ends before it starts.
        let span = try reader.number()
        let rest = try reader.number()
        self.init(
            movement: movement,
            targetSets: sets,
            repRange: lowest...(lowest + span),
            rest: rest == LinkFormat.noRest ? nil : .seconds(rest - 1)
        )
    }
}

extension SharedMovement {
    // The checksum has already ruled out damage, so an unknown position means that a newer app
    // version added an exercise, muscle group or equipment type.
    init(from reader: inout ByteReader) throws(WorkoutLinkError) {
        let code = try reader.number()
        guard code == LinkFormat.customMovement else {
            guard let id = ExerciseLibrary.id(atPosition: code - 1) else { throw .newerVersion }
            self = .builtIn(id)
            return
        }
        let name = try reader.text()
        let muscle = try reader.number()
        let equipment = try reader.number()
        guard LinkFormat.muscleGroups.indices.contains(muscle), LinkFormat.equipment.indices.contains(equipment)
        else { throw .newerVersion }
        self = .custom(
            CustomMovement(
                name: name,
                muscleGroup: LinkFormat.muscleGroups[muscle],
                equipment: LinkFormat.equipment[equipment]
            )
        )
    }
}
