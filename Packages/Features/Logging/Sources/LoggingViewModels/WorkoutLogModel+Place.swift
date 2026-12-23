import Domain

extension WorkoutLogModel {
    /// Whether the workout can still move to another place: it follows a routine and nothing is
    /// checked off.
    public var canTrainElsewhere: Bool { isActive && routine != nil && !hasCompletedSets }

    /// Replaces the planned sets with those of `version`, the routine as it is done at the place
    /// the person moved to.
    public func trainElsewhere(with version: Routine) async {
        guard canTrainElsewhere, var moved = workout, let previous = routine, version.id != previous.id else { return }
        do {
            try await loadContext(routineID: version.id, exerciseIDs: Set(version.exercises.map(\.exerciseID)))
        } catch {
            failure = .loadFailed
            return
        }
        moved.routineID = version.id
        moved.gymProfileID = version.gymProfileID
        moved.revision = await dependencies.revisions.next()
        let planned = plannedSets(of: version, in: moved)
        let replaced = setList.sets.map { set in
            var set = set
            set.deletedAt = dependencies.now()
            set.revision = moved.revision
            return set
        }
        do {
            try await dependencies.workouts.save(moved, sets: replaced + planned)
        } catch {
            await keep(previous)
            return
        }
        setList = SetList(planned)
        workout = moved
    }

    /// Goes back to `previous` after a move that couldn't be saved.
    private func keep(_ previous: Routine) async {
        do {
            try await loadContext(routineID: previous.id, exerciseIDs: Set(setList.sets.map(\.exerciseID)))
            failure = .saveFailed
        } catch {
            failure = .loadFailed
        }
    }
}
