import CoreGraphics
import Testing
@testable import BrightnessKeysAdapters

@Test func overlayIsCenteredHorizontallyEightyPointsAboveTheBottomOfTheDisplay() {
    let display = CGRect(x: 0, y: 0, width: 1920, height: 1080)

    #expect(IndicatorPlacement.frame(size: CGSize(width: 300, height: 60), in: display) == CGRect(x: 810, y: 80, width: 300, height: 60))
}

@Test func overlayUsesTheDisplayOriginWhenTheDisplayIsOffsetRight() {
    let display = CGRect(x: 1920, y: 0, width: 2560, height: 1440)

    #expect(IndicatorPlacement.frame(size: CGSize(width: 300, height: 60), in: display) == CGRect(x: 3050, y: 80, width: 300, height: 60))
}

@Test func overlayStaysOnADisplayWithNegativeOrigins() {
    let left = CGRect(x: -2560, y: 0, width: 2560, height: 1440)
    let above = CGRect(x: 0, y: -1440, width: 2560, height: 1440)

    #expect(IndicatorPlacement.frame(size: CGSize(width: 300, height: 60), in: left) == CGRect(x: -1430, y: 80, width: 300, height: 60))
    #expect(IndicatorPlacement.frame(size: CGSize(width: 300, height: 60), in: above) == CGRect(x: 1130, y: -1360, width: 300, height: 60))
}

@Test func overlayLargerThanTheDisplayIsClampedToTheDisplayFrame() {
    let display = CGRect(x: 0, y: 0, width: 1920, height: 1080)

    #expect(IndicatorPlacement.frame(size: CGSize(width: 3000, height: 2000), in: display) == display)
    #expect(IndicatorPlacement.frame(size: CGSize(width: 3000, height: 200), in: display) == CGRect(x: 0, y: 80, width: 1920, height: 200))
}
