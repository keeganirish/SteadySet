#!/usr/bin/env python3
"""Writes a SteadySet backup file with twelve weeks of sample training for App Store screenshots.

Dates are relative to today, so the current week always has two workouts done, one due today
and two planned. Usage: seed.py <output.json>
"""
import json
import sys
import uuid
from datetime import datetime, timedelta

GRAMS_PER_POUND = 453.59237
WEEKS = 12
NODE = "5EED0000-0000-4000-8000-000000000001"

# Built-in exercise IDs are "SSEX" plus the exercise's index in ExerciseLibrary.
BENCH, INCLINE, SQUAT, LEG_PRESS, DEADLIFT, RDL, LEG_CURL, HIP_THRUST, CALF = 0, 1, 5, 7, 10, 11, 12, 13, 14
OVERHEAD, LATERAL, FACE_PULL, PULLDOWN, ROW, CABLE_ROW, CURL, HAMMER, PUSHDOWN = 15, 17, 18, 20, 21, 22, 24, 26, 27
LEG_EXTENSION, SHOULDER_PRESS, DB_BENCH, DB_ROW = 8, 16, 38, 23

# Routine: day offset from today, then (exercise, sets, low reps, high reps, first weight, step, rest).
ROUTINES = [
    ("Pull Day", -2, [(DEADLIFT, 3, 4, 6, 245, 10, 180), (PULLDOWN, 3, 8, 10, 120, 5, 120),
                      (CABLE_ROW, 3, 8, 10, 110, 5, 120), (FACE_PULL, 3, 12, 15, 40, 5, 90),
                      (CURL, 3, 8, 10, 60, 5, 90)]),
    ("Leg Day", -1, [(SQUAT, 3, 5, 7, 205, 10, 180), (RDL, 3, 8, 10, 155, 10, 120),
                     (LEG_PRESS, 3, 10, 12, 270, 20, 120), (LEG_CURL, 3, 10, 12, 80, 5, 90),
                     (CALF, 3, 12, 15, 120, 10, 90)]),
    ("Push Day", 0, [(BENCH, 3, 6, 8, 145, 10, 180), (INCLINE, 3, 8, 10, 50, 5, 120),
                     (OVERHEAD, 3, 6, 8, 85, 5, 180), (LATERAL, 3, 12, 15, 15, 2.5, 90),
                     (PUSHDOWN, 3, 10, 12, 45, 5, 90)]),
    ("Upper Body", 2, [(DB_BENCH, 3, 8, 10, 60, 5, 120), (ROW, 3, 8, 10, 125, 5, 120),
                       (SHOULDER_PRESS, 3, 8, 10, 40, 5, 120), (HAMMER, 3, 10, 12, 25, 2.5, 90)]),
    ("Lower Body", 3, [(HIP_THRUST, 3, 8, 10, 185, 10, 120), (LEG_EXTENSION, 3, 10, 12, 90, 5, 90),
                       (DB_ROW, 3, 8, 10, 60, 5, 120)]),
]


def identifier(*parts):
    return str(uuid.uuid5(uuid.NAMESPACE_OID, "/".join(map(str, parts)))).upper()


def exercise_id(index):
    return f"53534558-0000-0000-0000-{index:012X}"


def grams(pounds):
    return round(pounds * GRAMS_PER_POUND)


def stamp(moment):
    return datetime.utcfromtimestamp(moment.timestamp()).strftime("%Y-%m-%dT%H:%M:%S.000Z")


def revision(moment):
    return f"{int(moment.timestamp() * 1000):015d}-000000000-{NODE}"


def session(plan, week):
    """Double progression: reps climb for three weeks to the top of the range, then weight goes up."""
    index, sets, low, high, first, step, rest = plan
    weight = first + step * (week // 3)
    short = 2 - week % 3
    return [(index, weight, max(low, high - (short if n else short // 2)), rest) for n in range(sets)]


def workout(name, plans, start, week):
    clock = start
    sets = []
    for plan in plans:
        for index, weight, reps, rest in session(plan, week):
            clock += timedelta(seconds=rest + 45)
            sets.append({
                "id": identifier(name, start, len(sets)), "exerciseID": exercise_id(index),
                "position": len(sets), "kind": "working", "reps": reps, "grams": grams(weight),
                "completedAt": stamp(clock), "revision": revision(clock),
            })
    return {
        "id": identifier("workout", name, start), "routineID": identifier("routine", name),
        "startedAt": stamp(start), "endedAt": stamp(clock + timedelta(minutes=2)),
        "sets": sets, "revision": revision(clock),
    }


def main(path):
    today = datetime.now().replace(hour=17, minute=40, second=0, microsecond=0)
    created = today - timedelta(weeks=WEEKS + 1)
    routines, workouts, days, planned = [], [], [], []
    for name, offset, plans in ROUTINES:
        weekday = (today + timedelta(days=offset)).isoweekday() % 7 + 1
        days.append(weekday)
        planned.append({"weekday": weekday, "routineID": identifier("routine", name), "revision": revision(created)})
        routines.append({
            "id": identifier("routine", name), "name": name,
            "exercises": [{
                "id": identifier("entry", name, index), "exerciseID": exercise_id(index),
                "targetSets": sets, "minReps": low, "maxReps": high, "restSeconds": rest,
            } for index, sets, low, high, _, _, rest in plans],
            "revision": revision(created),
        })
        weeks_ago = 0 if offset < 0 else 1
        for week in range(WEEKS):
            start = today + timedelta(days=offset - 7 * (WEEKS - 1 - week + weeks_ago))
            workouts.append(workout(name, plans, start, week))
    weights = [{
        "id": identifier("weight", week), "grams": grams(176 + week * 0.5 + (0.4 if week % 2 else 0)),
        "measuredAt": stamp(today - timedelta(days=1 + 7 * (WEEKS - 1 - week), hours=10)),
        "revision": revision(created),
    } for week in range(WEEKS)]
    backup = {
        "version": 1, "exportedAt": stamp(today - timedelta(days=1)),
        "profile": {
            "id": identifier("profile"), "weightUnit": "lb", "defaultRestSeconds": 120,
            "training": {"goal": "muscle", "experience": "experienced", "weekdays": sorted(days),
                         "equipment": "fullGym", "hasPullUpBar": True},
            "hasFinishedOnboarding": True, "revision": revision(created),
        },
        "exercises": [], "routines": routines, "plannedDays": planned,
        "switchedDays": [], "places": [], "workouts": workouts, "bodyWeights": weights,
    }
    with open(path, "w", encoding="utf-8") as file:
        json.dump(backup, file, indent=1)


if __name__ == "__main__":
    main(sys.argv[1])
