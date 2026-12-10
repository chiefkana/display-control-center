import BrightnessKeys

public struct MediaKeyEvent: Sendable, Hashable {
    public let keyCode: Int
    public let keyFlags: Int
    public let isKeyDown: Bool
    public let isRepeat: Bool

    public static func decode(data1: Int) -> MediaKeyEvent {
        let keyFlags = data1 & 0xFFFF
        return MediaKeyEvent(
            keyCode: (data1 & 0xFFFF_0000) >> 16,
            keyFlags: keyFlags,
            isKeyDown: ((keyFlags & 0xFF00) >> 8) == 0xA,
            isRepeat: (keyFlags & 1) != 0
        )
    }

    public var brightnessKey: BrightnessKey? {
        switch keyCode {
        case 2: .up
        case 3: .down
        default: nil
        }
    }
}
