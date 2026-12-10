import Testing
@testable import BrightnessKeysAdapters

@Test func keyDownBrightnessUpDecodesCodeAndFlags() {
    let event = MediaKeyEvent.decode(data1: (2 << 16) | (0xA << 8))

    #expect(event.keyCode == 2)
    #expect(event.keyFlags == 0xA00)
    #expect(event.isKeyDown)
    #expect(!event.isRepeat)
}

@Test func keyUpBrightnessUpDecodesAsNotKeyDown() {
    let up = MediaKeyEvent.decode(data1: (2 << 16) | (0xB << 8))
    let down = MediaKeyEvent.decode(data1: (2 << 16) | (0xA << 8))

    #expect(up.keyCode == 2)
    #expect(!up.isKeyDown)
    #expect(down.isKeyDown)
}

@Test func repeatBitMarksAutoRepeatKeyDown() {
    let repeating = MediaKeyEvent.decode(data1: (3 << 16) | (0xA << 8) | 0x1)
    let first = MediaKeyEvent.decode(data1: (3 << 16) | (0xA << 8))

    #expect(repeating.isKeyDown)
    #expect(repeating.isRepeat)
    #expect(!first.isRepeat)
}

@Test func keyDownBrightnessDownDecodesCodeThree() {
    let event = MediaKeyEvent.decode(data1: (3 << 16) | (0xA << 8))

    #expect(event.keyCode == 3)
    #expect(event.isKeyDown)
}

@Test func brightnessUpCodeMapsToUp() {
    #expect(MediaKeyEvent.decode(data1: (2 << 16) | (0xA << 8)).brightnessKey == .up)
}

@Test func brightnessDownCodeMapsToDown() {
    #expect(MediaKeyEvent.decode(data1: (3 << 16) | (0xA << 8)).brightnessKey == .down)
}

@Test func brightnessKeyIsReportedOnKeyUpSoTheTapCanMatchIt() {
    #expect(MediaKeyEvent.decode(data1: (3 << 16) | (0xB << 8)).brightnessKey == .down)
}

@Test func volumeKeyHasNoBrightnessKeyWhileBrightnessUpDoes() {
    let volume = MediaKeyEvent.decode(data1: (0 << 16) | (0xA << 8))
    let brightness = MediaKeyEvent.decode(data1: (2 << 16) | (0xA << 8))

    #expect(volume.brightnessKey == nil)
    #expect(brightness.brightnessKey == .up)
}
