import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct RestTimerModelTests {
    private let minute = Duration.seconds(60)

    @Test("A rest that runs out plays the alert and counts as finished")
    func finishes() async {
        let fixture = LoggingFixture(restEnds: true)
        let timer = RestTimerModel(dependencies: fixture.dependencies)

        timer.start(minute)
        await timer.countdown?.value
        await timer.alertsSettled()

        #expect(!timer.isRunning)
        #expect(timer.finishedCount == 1)
        #expect(await fixture.alerts.events.last == .played)
    }

    @Test("Plus and minus move the end by one step and reschedule the alert")
    func adjusts() async {
        let fixture = LoggingFixture()
        let timer = RestTimerModel(dependencies: fixture.dependencies)
        let end = LoggingFixture.now.addingTimeInterval(minute.timeInterval)
        let step = RoutineExercise.restAdjustment.timeInterval

        timer.start(minute)
        timer.adjust(longer: true)
        #expect(timer.endsAt == end.addingTimeInterval(step))

        timer.adjust(longer: false)
        timer.adjust(longer: false)
        await timer.alertsSettled()

        let shorter = DateInterval(start: LoggingFixture.now, end: end.addingTimeInterval(-step))
        #expect(timer.endsAt == shorter.end)
        #expect(await fixture.alerts.events.last == .scheduled(shorter))
    }

    @Test("A rest that ended while the app was suspended doesn't sound again on return")
    func finishesLate() async {
        let clock = MovableClock(LoggingFixture.now)
        let fixture = LoggingFixture(restEnds: true, now: { clock.now })
        let timer = RestTimerModel(dependencies: fixture.dependencies)

        timer.start(minute)
        clock.advance(by: minute.timeInterval * 2)
        await timer.countdown?.value
        await timer.alertsSettled()

        #expect(!timer.isRunning)
        #expect(timer.finishedCount == 0)
        #expect(await fixture.alerts.events.last == .cancelled)
    }

    @Test("An exercise with no rest starts no countdown and sounds nothing")
    func noRest() async {
        let fixture = LoggingFixture(restEnds: true)
        let timer = RestTimerModel(dependencies: fixture.dependencies)

        timer.start(.zero)
        await timer.alertsSettled()

        #expect(!timer.isRunning)
        #expect(await fixture.alerts.events == [.cancelled])
    }

    @Test("Skipping, or shortening below zero, ends the rest and withdraws the alert")
    func skips() async {
        let fixture = LoggingFixture()
        let timer = RestTimerModel(dependencies: fixture.dependencies)

        timer.start(RoutineExercise.restAdjustment)
        timer.adjust(longer: false)
        await timer.alertsSettled()

        #expect(!timer.isRunning)
        #expect(timer.finishedCount == 0)
        #expect(await fixture.alerts.events.last == .cancelled)
    }
}

/// A clock the test moves by hand.
private final class MovableClock: @unchecked Sendable {  // SAFETY: `time` is only touched under `lock`
    private let lock = NSLock()
    private var time: Date

    init(_ start: Date) { time = start }

    var now: Date { lock.withLock { time } }

    func advance(by interval: TimeInterval) {
        lock.withLock { time = time.addingTimeInterval(interval) }
    }
}
