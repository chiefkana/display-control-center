import Brightness
import Testing
@testable import BrightnessKeysAdapters

@Test func percentRoundsHalfAwayFromZero() {
    #expect(IndicatorContent(level: BrightnessLevel(0.125), mode: .hardware).percent == 13)
    #expect(IndicatorContent(level: BrightnessLevel(0.5625), mode: .hardware).percent == 56)
}

@Test func percentIsZeroAtTheFloorAndOneHundredAtFull() {
    #expect(IndicatorContent(level: BrightnessLevel(0), mode: .hardware).percent == 0)
    #expect(IndicatorContent(level: BrightnessLevel.full, mode: .hardware).percent == 100)
}

@Test func fillFractionIsTheLevelValue() {
    #expect(IndicatorContent(level: BrightnessLevel(0.3), mode: .hardware).fillFraction == 0.3)
}

@Test func onlySoftwareDimmingIsReportedAsSoftwareDimmed() {
    #expect(IndicatorContent(level: BrightnessLevel(0.5), mode: .softwareDimming).isSoftwareDimmed)
    #expect(!IndicatorContent(level: BrightnessLevel(0.5), mode: .hardware).isSoftwareDimmed)
}

@Test func hardwareCaptionIsOnlyThePercent() {
    #expect(IndicatorContent(level: BrightnessLevel(0.5625), mode: .hardware).caption == "56%")
}

@Test func softwareDimmingCaptionNamesTheMode() {
    #expect(IndicatorContent(level: BrightnessLevel(0.5625), mode: .softwareDimming).caption == "56% · Software dimming")
}

@Test func levelBelowHalfShowsTheDimSunSymbol() {
    #expect(IndicatorContent(level: BrightnessLevel(0.4999), mode: .hardware).symbolName == "sun.min")
}

@Test func levelAtHalfShowsTheBrightSunSymbol() {
    #expect(IndicatorContent(level: BrightnessLevel(0.5), mode: .hardware).symbolName == "sun.max")
}
