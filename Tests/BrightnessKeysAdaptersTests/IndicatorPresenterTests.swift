import Brightness
import DisplayKernel
import Testing
@testable import BrightnessKeysAdapters

private let main = DisplayID(1)
private let dell = DisplayID(2)

@MainActor
private final class Harness {
    let window = FakeIndicatorWindow()
    let scheduler = FakeBrightnessScheduler()
    let presenter: IndicatorPresenter

    init() {
        presenter = IndicatorPresenter(window: window, scheduler: scheduler)
    }
}

@MainActor
@Test func showPassesTheLevelAndModeToTheWindowForThatDisplay() {
    let harness = Harness()

    harness.presenter.show(BrightnessLevel(0.5), on: dell, mode: .softwareDimming)

    #expect(harness.window.calls == [.show(IndicatorContent(level: BrightnessLevel(0.5), mode: .softwareDimming), dell)])
}

@MainActor
@Test func nothingIsScheduledBeforeTheFirstShow() {
    let harness = Harness()

    #expect(harness.scheduler.scheduled.isEmpty)
    #expect(harness.window.calls.isEmpty)
}

@MainActor
@Test func indicatorHidesOnItsDisplayOneAndAHalfSecondsAfterAShow() {
    let harness = Harness()

    harness.presenter.show(BrightnessLevel(0.5), on: main, mode: .hardware)
    harness.scheduler.advance(by: .milliseconds(1400))
    #expect(harness.window.calls.count == 1)

    harness.scheduler.advance(by: .milliseconds(200))
    #expect(harness.window.calls.last == .hide(main))
}

@MainActor
@Test func noWorkIsPendingAfterTheIndicatorHides() {
    let harness = Harness()

    harness.presenter.show(BrightnessLevel(0.5), on: main, mode: .hardware)
    harness.scheduler.advance(by: .seconds(5))

    #expect(harness.scheduler.pending.isEmpty)
}

@MainActor
@Test func aShowWhileVisibleLeavesExactlyOnePendingHide() {
    let harness = Harness()

    for _ in 0..<5 {
        harness.presenter.show(BrightnessLevel(0.5), on: main, mode: .hardware)
        harness.scheduler.advance(by: .milliseconds(100))
    }

    #expect(harness.scheduler.pending.count == 1)
}

@MainActor
@Test func aShowWhileVisibleDefersTheHideToOneAndAHalfSecondsAfterTheLastShow() {
    let harness = Harness()

    harness.presenter.show(BrightnessLevel(0.5), on: main, mode: .hardware)
    harness.scheduler.advance(by: .seconds(1))
    harness.presenter.show(BrightnessLevel(0.6), on: main, mode: .hardware)
    harness.scheduler.advance(by: .milliseconds(1400))
    #expect(!harness.window.calls.contains(.hide(main)))

    harness.scheduler.advance(by: .milliseconds(200))
    #expect(harness.window.calls.filter { $0 == .hide(main) }.count == 1)
}

@MainActor
@Test func showingOnAnotherDisplayHidesThePreviousDisplayFirst() {
    let harness = Harness()

    harness.presenter.show(BrightnessLevel(0.5), on: main, mode: .hardware)
    harness.presenter.show(BrightnessLevel(0.7), on: dell, mode: .hardware)

    #expect(harness.window.calls == [
        .show(IndicatorContent(level: BrightnessLevel(0.5), mode: .hardware), main),
        .hide(main),
        .show(IndicatorContent(level: BrightnessLevel(0.7), mode: .hardware), dell),
    ])
}

@MainActor
@Test func afterSwitchingDisplaysOnlyTheNewDisplayIsHiddenLater() {
    let harness = Harness()

    harness.presenter.show(BrightnessLevel(0.5), on: main, mode: .hardware)
    harness.presenter.show(BrightnessLevel(0.7), on: dell, mode: .hardware)
    harness.scheduler.advance(by: .seconds(5))

    #expect(harness.window.calls.last == .hide(dell))
    #expect(harness.window.calls.filter { $0 == .hide(main) }.count == 1)
}

@MainActor
@Test func switchingDisplaysWhileTheFirstIsVisibleHidesTheFirstThenShowsTheSecond() {
    let harness = Harness()

    harness.presenter.show(BrightnessLevel(0.5), on: main, mode: .hardware)
    harness.scheduler.advance(by: .seconds(1))
    harness.presenter.show(BrightnessLevel(0.7), on: dell, mode: .hardware)

    #expect(harness.window.calls == [
        .show(IndicatorContent(level: BrightnessLevel(0.5), mode: .hardware), main),
        .hide(main),
        .show(IndicatorContent(level: BrightnessLevel(0.7), mode: .hardware), dell),
    ])
}

@MainActor
@Test func aShowAfterTheHideFiredOnAnotherDisplayDoesNotHideThatDisplayAgain() {
    let harness = Harness()

    harness.presenter.show(BrightnessLevel(0.5), on: main, mode: .hardware)
    harness.scheduler.advance(by: .seconds(5))
    harness.presenter.show(BrightnessLevel(0.7), on: dell, mode: .hardware)

    #expect(harness.window.calls == [
        .show(IndicatorContent(level: BrightnessLevel(0.5), mode: .hardware), main),
        .hide(main),
        .show(IndicatorContent(level: BrightnessLevel(0.7), mode: .hardware), dell),
    ])
}

@MainActor
@Test func switchingDisplaysGivesTheNewDisplayAFullVisibleTimeFromItsOwnShow() {
    let harness = Harness()

    harness.presenter.show(BrightnessLevel(0.5), on: main, mode: .hardware)
    harness.scheduler.advance(by: .seconds(1))
    harness.presenter.show(BrightnessLevel(0.7), on: dell, mode: .hardware)
    harness.scheduler.advance(by: .milliseconds(1400))

    #expect(!harness.window.calls.contains(.hide(dell)))

    harness.scheduler.advance(by: .milliseconds(100))
    #expect(harness.window.calls.last == .hide(dell))
}

@MainActor
@Test func aShowWhileVisibleWithANewLevelShowsTheNewContentOnTheSameDisplay() {
    let harness = Harness()

    harness.presenter.show(BrightnessLevel(0.5), on: main, mode: .hardware)
    harness.scheduler.advance(by: .milliseconds(500))
    harness.presenter.show(BrightnessLevel(0.6), on: main, mode: .softwareDimming)

    #expect(harness.window.calls == [
        .show(IndicatorContent(level: BrightnessLevel(0.5), mode: .hardware), main),
        .show(IndicatorContent(level: BrightnessLevel(0.6), mode: .softwareDimming), main),
    ])
}
