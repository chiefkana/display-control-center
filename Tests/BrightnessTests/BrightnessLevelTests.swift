import Testing
@testable import Brightness

@Test func levelBelowZeroIsClampedToZero() {
    #expect(BrightnessLevel(-0.5).value == 0)
}

@Test func levelAboveOneIsClampedToOne() {
    #expect(BrightnessLevel(1.5).value == 1)
}

@Test func levelInsideRangeIsKept() {
    #expect(BrightnessLevel(0.42).value == 0.42)
}

@Test func levelsAreOrderedByValue() {
    #expect(BrightnessLevel(0.2) < BrightnessLevel(0.7))
    #expect(!(BrightnessLevel(0.7) < BrightnessLevel(0.2)))
    #expect(BrightnessLevel(0.3) == BrightnessLevel(0.3))
}

@Test func fullIsTheHighestLevelAndDimmingFloorIsTenPercent() {
    #expect(BrightnessLevel.full.value == 1)
    #expect(BrightnessLevel.dimmingFloor.value == 0.1)
}

@Test func notANumberLevelIsDefinedAsZero() {
    #expect(BrightnessLevel(.nan).value == 0)
    #expect(BrightnessLevel(.nan) == BrightnessLevel(0))
}

@Test func notANumberLevelHashesLikeZero() {
    #expect(Set([BrightnessLevel(.nan), BrightnessLevel(0)]).count == 1)
}

@Test func positiveInfinityIsClampedToOne() {
    #expect(BrightnessLevel(.infinity).value == 1)
}

@Test func negativeInfinityIsClampedToZero() {
    #expect(BrightnessLevel(-.infinity).value == 0)
}
