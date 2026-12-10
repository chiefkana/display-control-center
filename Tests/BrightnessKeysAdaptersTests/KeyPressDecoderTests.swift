import BrightnessKeys
import Testing
@testable import BrightnessKeysAdapters

private let noModifiers = ModifierFlags()
private let optionOnly = ModifierFlags(option: true)
private let shiftOnly = ModifierFlags(shift: true)
private let optionAndShift = ModifierFlags(option: true, shift: true)

@Test func brightnessUpKeyDownIsAPress() {
    let press = KeyPressDecoder.press(from: mediaEvent(brightnessUp), modifiers: noModifiers)

    #expect(press == KeyPress(key: .up, isFineStep: false))
}

@Test func brightnessDownKeyDownIsAPress() {
    let press = KeyPressDecoder.press(from: mediaEvent(brightnessDown), modifiers: noModifiers)

    #expect(press == KeyPress(key: .down, isFineStep: false))
}

@Test func autoRepeatKeyDownIsAPressSoHoldingKeepsStepping() {
    let press = KeyPressDecoder.press(from: mediaEvent(brightnessDown, repeating: true), modifiers: noModifiers)

    #expect(press == KeyPress(key: .down, isFineStep: false))
}

@Test func brightnessKeyUpIsNotAPressWhileTheKeyDownIs() {
    let down = KeyPressDecoder.press(from: mediaEvent(brightnessUp), modifiers: noModifiers)
    let up = KeyPressDecoder.press(from: mediaEvent(brightnessUp, down: false), modifiers: noModifiers)

    #expect(down == KeyPress(key: .up, isFineStep: false))
    #expect(up == nil)
}

@Test func volumeKeyDownIsNotAPressWhileBrightnessKeyDownIs() {
    let brightness = KeyPressDecoder.press(from: mediaEvent(brightnessUp), modifiers: noModifiers)
    let volume = KeyPressDecoder.press(from: mediaEvent(volumeUp), modifiers: noModifiers)

    #expect(brightness == KeyPress(key: .up, isFineStep: false))
    #expect(volume == nil)
}

@Test func optionAloneIsNotAFineStepWhileOptionAndShiftIs() {
    let option = KeyPressDecoder.press(from: mediaEvent(brightnessUp), modifiers: optionOnly)
    let both = KeyPressDecoder.press(from: mediaEvent(brightnessUp), modifiers: optionAndShift)

    #expect(option?.isFineStep == false)
    #expect(both?.isFineStep == true)
}

@Test func shiftAloneIsNotAFineStepWhileOptionAndShiftIs() {
    let shift = KeyPressDecoder.press(from: mediaEvent(brightnessUp), modifiers: shiftOnly)
    let both = KeyPressDecoder.press(from: mediaEvent(brightnessUp), modifiers: optionAndShift)

    #expect(shift?.isFineStep == false)
    #expect(both?.isFineStep == true)
}

@Test func noModifiersIsNotAFineStep() {
    let press = KeyPressDecoder.press(from: mediaEvent(brightnessDown), modifiers: noModifiers)

    #expect(press?.isFineStep == false)
}

@Test func optionAndShiftTogetherAreAFineStep() {
    let press = KeyPressDecoder.press(from: mediaEvent(brightnessDown), modifiers: optionAndShift)

    #expect(press == KeyPress(key: .down, isFineStep: true))
}

@Test func fineStepAppliesToAutoRepeatKeyDown() {
    let press = KeyPressDecoder.press(from: mediaEvent(brightnessUp, repeating: true), modifiers: optionAndShift)

    #expect(press == KeyPress(key: .up, isFineStep: true))
}
