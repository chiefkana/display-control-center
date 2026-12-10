import DisplayKernel
import Testing
@testable import Brightness

@MainActor
private final class Sends {
    private(set) var commands: [Command] = []
    private(set) var instants: [ContinuousClock.Instant] = []
    private let scheduler: FakeBrightnessScheduler

    init(scheduler: FakeBrightnessScheduler) {
        self.scheduler = scheduler
    }

    var gaps: [Duration] { zip(instants, instants.dropFirst()).map { $1 - $0 } }

    func record(_ level: BrightnessLevel, _ id: DisplayID) {
        commands.append(Command(level: level, id: id))
        instants.append(scheduler.now)
    }
}

@MainActor
private struct Setup {
    let scheduler = FakeBrightnessScheduler()
    let sends: Sends
    let throttle: DragThrottle

    init() {
        let scheduler = scheduler
        let sends = Sends(scheduler: scheduler)
        self.sends = sends
        throttle = DragThrottle(
            scheduler: scheduler,
            now: { scheduler.now },
            send: { sends.record($0, $1) }
        )
    }

    func drag(_ value: Double, on id: DisplayID = dell) {
        throttle.drag(to: BrightnessLevel(value), on: id)
    }

    func sent(_ value: Double, on id: DisplayID = dell) -> Command {
        Command(level: BrightnessLevel(value), id: id)
    }
}

@MainActor
@Test func minimumIntervalIsFiftyMilliseconds() {
    #expect(DragThrottle.minimumInterval == .milliseconds(50))
}

@MainActor
@Test func firstDragValueIsSentImmediately() {
    let setup = Setup()

    setup.drag(0.5)

    #expect(setup.sends.commands == [setup.sent(0.5)])
}

@MainActor
@Test func firstDragValueSchedulesNothing() {
    let setup = Setup()

    setup.drag(0.5)

    #expect(setup.scheduler.pending.isEmpty)
}

@MainActor
@Test func valueWithinFiftyMillisecondsOfTheLastSendIsNotSentImmediately() {
    let setup = Setup()
    setup.drag(0.5)
    setup.scheduler.advance(by: .milliseconds(10))

    setup.drag(0.6)

    #expect(setup.sends.commands == [setup.sent(0.5)])
}

@MainActor
@Test func pendingValueIsNotSentBeforeFiftyMillisecondsHavePassed() {
    let setup = Setup()
    setup.drag(0.5)
    setup.scheduler.advance(by: .milliseconds(10))
    setup.drag(0.6)

    setup.scheduler.advance(by: .milliseconds(39))

    #expect(setup.sends.commands == [setup.sent(0.5)])
}

@MainActor
@Test func pendingValueIsSentOnceFiftyMillisecondsHavePassedSinceTheLastSend() {
    let setup = Setup()
    setup.drag(0.5)
    setup.scheduler.advance(by: .milliseconds(10))
    setup.drag(0.6)

    setup.scheduler.advance(by: .milliseconds(40))

    #expect(setup.sends.commands == [setup.sent(0.5), setup.sent(0.6)])
    #expect(setup.sends.gaps == [.milliseconds(50)])
}

@MainActor
@Test func onlyTheLatestValueOfABurstIsSentAfterTheInterval() {
    let setup = Setup()
    setup.drag(0.1)
    setup.drag(0.2)
    setup.drag(0.3)
    setup.drag(0.4)

    setup.scheduler.advance(by: .milliseconds(50))

    #expect(setup.sends.commands == [setup.sent(0.1), setup.sent(0.4)])
}

@MainActor
@Test func aBurstKeepsAtMostOneScheduledWorkPending() {
    let setup = Setup()
    setup.drag(0.1)
    setup.drag(0.2)
    setup.drag(0.3)
    setup.drag(0.4)

    #expect(setup.scheduler.pending.count == 1)
}

@MainActor
@Test func continuousDraggingSendsAtMostOnceEveryFiftyMilliseconds() {
    let setup = Setup()

    for step in 1...20 {
        setup.drag(Double(step) / 20)
        setup.scheduler.advance(by: .milliseconds(10))
    }
    setup.scheduler.advance(by: .milliseconds(100))

    let gaps = setup.sends.gaps
    #expect(gaps.allSatisfy { $0 >= .milliseconds(50) })
    #expect(setup.sends.commands.count > 1)
}

@MainActor
@Test func continuousDraggingAlwaysEndsWithTheFinalValue() {
    let setup = Setup()

    for step in 1...20 {
        setup.drag(Double(step) / 20)
        setup.scheduler.advance(by: .milliseconds(10))
    }
    setup.scheduler.advance(by: .milliseconds(100))

    #expect(setup.sends.commands.last == setup.sent(1))
}

@MainActor
@Test func valueSentByTheTrailingSendStartsANewInterval() {
    let setup = Setup()
    setup.drag(0.5)
    setup.drag(0.6)
    setup.scheduler.advance(by: .milliseconds(50))

    setup.drag(0.7)
    setup.scheduler.advance(by: .milliseconds(49))

    #expect(setup.sends.commands == [setup.sent(0.5), setup.sent(0.6)])
    setup.scheduler.advance(by: .milliseconds(1))
    #expect(setup.sends.commands.last == setup.sent(0.7))
}

@MainActor
@Test func valueEqualToTheLastSentValueWithNothingPendingIsNotSentAgain() {
    let setup = Setup()
    setup.drag(0.5)
    setup.scheduler.advance(by: .milliseconds(100))

    setup.drag(0.5)

    #expect(setup.sends.commands == [setup.sent(0.5)])
    #expect(setup.scheduler.pending.isEmpty)
}

@MainActor
@Test func repeatedEqualValueWithinTheIntervalSchedulesNothing() {
    let setup = Setup()
    setup.drag(0.5)

    setup.drag(0.5)
    setup.drag(0.5)

    #expect(setup.sends.commands == [setup.sent(0.5)])
    #expect(setup.scheduler.pending.isEmpty)
}

@MainActor
@Test func afterAQuietPeriodANewDragIsSentImmediately() {
    let setup = Setup()
    setup.drag(0.5)
    setup.scheduler.advance(by: .seconds(2))

    setup.drag(0.8)

    #expect(setup.sends.commands == [setup.sent(0.5), setup.sent(0.8)])
}

@MainActor
@Test func displaysThrottleIndependently() {
    let setup = Setup()
    setup.drag(0.5, on: dell)
    setup.drag(0.6, on: dell)

    setup.drag(0.3, on: lg)

    #expect(setup.sends.commands == [setup.sent(0.5, on: dell), setup.sent(0.3, on: lg)])
}

@MainActor
@Test func eachDisplayGetsItsOwnFinalValue() {
    let setup = Setup()
    setup.drag(0.5, on: dell)
    setup.drag(0.6, on: dell)
    setup.drag(0.3, on: lg)
    setup.drag(0.2, on: lg)

    setup.scheduler.advance(by: .milliseconds(50))

    #expect(setup.sends.commands.filter { $0.id == dell }.last == setup.sent(0.6, on: dell))
    #expect(setup.sends.commands.filter { $0.id == lg }.last == setup.sent(0.2, on: lg))
}

@MainActor
@Test func nothingIsScheduledAfterTheTrailingSend() {
    let setup = Setup()
    setup.drag(0.5)
    setup.drag(0.6)

    setup.scheduler.advance(by: .milliseconds(50))

    #expect(setup.scheduler.pending.isEmpty)
}

@MainActor
@Test func idleThrottleLeavesNoWorkScheduledOnAnyDisplay() {
    let setup = Setup()
    setup.drag(0.5, on: dell)
    setup.drag(0.6, on: dell)
    setup.drag(0.3, on: lg)
    setup.drag(0.2, on: lg)

    setup.scheduler.advance(by: .seconds(1))

    #expect(setup.scheduler.pending.isEmpty)
}

@MainActor
@Test func aNewDragAfterTheTrailingSendAndAQuietPeriodIsSentImmediately() {
    let setup = Setup()
    setup.drag(0.5)
    setup.drag(0.6)
    setup.scheduler.advance(by: .seconds(2))

    setup.drag(0.9)

    #expect(setup.sends.commands == [setup.sent(0.5), setup.sent(0.6), setup.sent(0.9)])
    #expect(setup.sends.gaps.last! > .milliseconds(50))
}

@MainActor
@Test func theTrailingSendOfOneDisplayLeavesAnotherDisplaysPendingValueScheduled() {
    let setup = Setup()
    setup.drag(0.5, on: dell)
    setup.drag(0.6, on: dell)
    setup.scheduler.advance(by: .milliseconds(20))
    setup.drag(0.3, on: lg)
    setup.drag(0.2, on: lg)

    setup.scheduler.advance(by: .milliseconds(30))

    #expect(setup.sends.commands.last == setup.sent(0.6, on: dell))
    #expect(setup.scheduler.pending.count == 1)
    setup.scheduler.advance(by: .milliseconds(20))
    #expect(setup.sends.commands.last == setup.sent(0.2, on: lg))
}

@MainActor
@Test func draggingBackToTheLastSentValueCancelsThePendingTrailingSend() {
    let setup = Setup()
    setup.drag(0.5)
    setup.scheduler.advance(by: .milliseconds(10))
    setup.drag(0.6)
    setup.scheduler.advance(by: .milliseconds(10))

    setup.drag(0.5)

    #expect(setup.scheduler.pending.isEmpty)
    setup.scheduler.advance(by: .milliseconds(200))
    #expect(setup.sends.commands == [setup.sent(0.5)])
}

@MainActor
@Test func aNewValueAfterDraggingBackToTheLastSentValueStillGetsItsTrailingSend() {
    let setup = Setup()
    setup.drag(0.5)
    setup.scheduler.advance(by: .milliseconds(10))
    setup.drag(0.6)
    setup.scheduler.advance(by: .milliseconds(10))
    setup.drag(0.5)

    setup.drag(0.7)
    setup.scheduler.advance(by: .milliseconds(50))

    #expect(setup.sends.commands == [setup.sent(0.5), setup.sent(0.7)])
}

@MainActor
@Test func afterDraggingBackToTheLastSentValueAndAQuietPeriodANewDragIsSentImmediately() {
    let setup = Setup()
    setup.drag(0.5)
    setup.scheduler.advance(by: .milliseconds(10))
    setup.drag(0.6)
    setup.scheduler.advance(by: .milliseconds(10))
    setup.drag(0.5)
    setup.scheduler.advance(by: .milliseconds(100))

    setup.drag(0.8)

    #expect(setup.sends.commands == [setup.sent(0.5), setup.sent(0.8)])
}

@MainActor
@Test func gapBetweenAnyTwoSendsStaysAtLeastFiftyMillisecondsAcrossAnIrregularDrag() {
    let setup = Setup()
    let script = irregularDrag(steps: 300)

    for step in script {
        setup.scheduler.advance(by: step.wait)
        setup.drag(step.value)
    }
    setup.scheduler.advance(by: .seconds(1))

    #expect(setup.sends.commands.count > 2)
    #expect(setup.sends.gaps.allSatisfy { $0 >= DragThrottle.minimumInterval })
    #expect(setup.sends.commands.last == setup.sent(script.last!.value))
    #expect(setup.scheduler.pending.isEmpty)
}

private func irregularDrag(steps: Int) -> [(wait: Duration, value: Double)] {
    var seed: UInt64 = 42
    func next(_ bound: UInt64) -> UInt64 {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return (seed >> 33) % bound
    }
    return (0..<steps).map { _ in
        (.milliseconds(Int(next(120))), Double(next(5)) / 4)
    }
}
