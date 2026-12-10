import Testing
@testable import BrightnessKeys

@Test func normalStepIsOneSixteenth() {
    #expect(KeyStep.size(isFineStep: false) == 1.0 / 16.0)
}

@Test func fineStepIsOneSixtyFourth() {
    #expect(KeyStep.size(isFineStep: true) == 1.0 / 64.0)
}
