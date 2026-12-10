import BrightnessKeys

public enum KeyPressDecoder {
    public static func press(from event: MediaKeyEvent, modifiers: ModifierFlags) -> KeyPress? {
        guard event.isKeyDown, let key = event.brightnessKey else { return nil }
        return KeyPress(key: key, isFineStep: modifiers.option && modifiers.shift)
    }
}
