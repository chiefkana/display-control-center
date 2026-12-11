import CoreGraphics
import DisplayKernel
import Testing
@testable import BrightnessKeysAdapters

private let external = DisplayID(2)
private let unplugged = DisplayID(9)

@MainActor
@Test func displayWithAFrameGetsThePlacedOverlayFrame() {
    let lookup = FakeDisplayFrames([external: CGRect(x: 1920, y: 0, width: 2560, height: 1440)])

    #expect(IndicatorTarget.frame(for: external, size: CGSize(width: 300, height: 60), lookup: lookup) == CGRect(x: 3050, y: 80, width: 300, height: 60))
}

@MainActor
@Test func unpluggedDisplayWithoutAFrameGetsNoOverlayFrame() {
    let lookup = FakeDisplayFrames([external: CGRect(x: 1920, y: 0, width: 2560, height: 1440)])

    #expect(IndicatorTarget.frame(for: unplugged, size: CGSize(width: 300, height: 60), lookup: lookup) == nil)
}
