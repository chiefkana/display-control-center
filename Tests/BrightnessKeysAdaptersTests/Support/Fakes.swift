import BrightnessKeys
@testable import BrightnessKeysAdapters

let brightnessUp = 2
let brightnessDown = 3
let volumeUp = 0

func mediaEvent(_ code: Int, down: Bool = true, repeating: Bool = false) -> MediaKeyEvent {
    let flags = (down ? 0xA : 0xB) << 8 | (repeating ? 1 : 0)
    return MediaKeyEvent.decode(data1: code << 16 | flags)
}

@MainActor
final class FakePermission: AccessibilityPermission {
    var isTrusted: Bool
    private(set) var promptCount = 0

    init(trusted: Bool) {
        isTrusted = trusted
    }

    func requestPrompt() {
        promptCount += 1
    }
}

@MainActor
final class FakeTapInstaller: TapInstaller {
    var installResult = true
    private(set) var installCount = 0
    private(set) var removeCount = 0
    private var handler: TapHandler?

    func install(handler: @escaping TapHandler) -> Bool {
        installCount += 1
        guard installResult else { return false }
        self.handler = handler
        return true
    }

    func remove() {
        removeCount += 1
        handler = nil
    }

    func deliver(_ event: MediaKeyEvent, modifiers: ModifierFlags = ModifierFlags()) -> TapDisposition? {
        handler?(event, modifiers)
    }
}
