import BrightnessKeys
import Testing
@testable import BrightnessKeysAdapters

@Test func handledOutcomeIsConsumedWhilePassedThroughAndUnhandledAreNot() {
    let handled = EventTapDecision.disposition(for: .handled)
    let passedThrough = EventTapDecision.disposition(for: .passedThrough)
    let unhandled = EventTapDecision.disposition(for: nil)

    #expect(handled == .consume)
    #expect(passedThrough == .passThrough)
    #expect(unhandled == .passThrough)
}
