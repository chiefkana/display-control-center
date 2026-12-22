import Testing
@testable import BrightnessKeys

@Test func normalStepIsOneThirtySecond() {
    #expect(KeyStep.size(isFineStep: false) == 1.0 / 32.0)
}

@Test func fineStepIsOneOneHundredTwentyEighth() {
    #expect(KeyStep.size(isFineStep: true) == 1.0 / 128.0)
}
