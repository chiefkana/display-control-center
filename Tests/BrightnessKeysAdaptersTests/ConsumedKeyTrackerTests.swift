import BrightnessKeys
import Testing
@testable import BrightnessKeysAdapters

@Test func keyUpIsConsumedWhenItsKeyDownWasConsumed() {
    var tracker = ConsumedKeyTracker()
    tracker.keyDown(consumed: true, key: .up)

    let consumed = tracker.keyUp(of: .up)

    #expect(consumed)
}

@Test func keyUpIsConsumedOnlyOnce() {
    var tracker = ConsumedKeyTracker()
    tracker.keyDown(consumed: true, key: .up)
    let consumedFirst = tracker.keyUp(of: .up)

    let consumedAgain = tracker.keyUp(of: .up)

    #expect(consumedFirst)
    #expect(!consumedAgain)
}

@Test func keyUpIsPassedThroughWhenItsKeyDownWasPassedThrough() {
    var tracker = ConsumedKeyTracker()
    tracker.keyDown(consumed: true, key: .up)
    tracker.keyDown(consumed: false, key: .down)

    let downConsumed = tracker.keyUp(of: .down)
    let upConsumed = tracker.keyUp(of: .up)

    #expect(!downConsumed)
    #expect(upConsumed)
}

@Test func keyUpWithoutAPriorKeyDownIsPassedThroughWhileAPairedKeyUpIsConsumed() {
    var tracker = ConsumedKeyTracker()
    tracker.keyDown(consumed: true, key: .down)

    let paired = tracker.keyUp(of: .down)
    let withoutDown = tracker.keyUp(of: .up)

    #expect(paired)
    #expect(!withoutDown)
}

@Test func lastKeyDownDecidesWhetherKeyUpIsConsumed() {
    var tracker = ConsumedKeyTracker()
    tracker.keyDown(consumed: true, key: .down)
    tracker.keyDown(consumed: false, key: .down)
    tracker.keyDown(consumed: true, key: .up)

    let downConsumed = tracker.keyUp(of: .down)
    let upConsumed = tracker.keyUp(of: .up)

    #expect(!downConsumed)
    #expect(upConsumed)
}

@Test func keyUpsOfDifferentKeysAreIndependent() {
    var tracker = ConsumedKeyTracker()
    tracker.keyDown(consumed: true, key: .up)
    tracker.keyDown(consumed: false, key: .down)

    let downConsumed = tracker.keyUp(of: .down)
    let upConsumed = tracker.keyUp(of: .up)

    #expect(!downConsumed)
    #expect(upConsumed)
}
