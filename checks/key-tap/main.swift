import AppKit
import BrightnessKeys
import BrightnessKeysAdapters

let consumesBrightnessKeys = CommandLine.arguments.dropFirst().first == "consume"
let permission = SystemAccessibilityPermission()
let cursorDisplays = ScreenCursorDisplays()
let controller = BrightnessKeyTapController(
    permission: permission,
    installer: CGEventTapInstaller(),
    handle: { press in
        let cursor = cursorDisplays.displayUnderCursor().map { String($0.rawValue) } ?? "nil"
        print("\(press.key == .up ? "up" : "down") fine=\(press.isFineStep) cursorDisplay=\(cursor)")
        return consumesBrightnessKeys ? .handled : .passedThrough
    }
)

for screen in NSScreen.screens {
    let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
    print("screen id=\(number?.uint32Value.description ?? "nil") name=\(screen.localizedName) frame=\(screen.frame)")
}
print("mode=\(consumesBrightnessKeys ? "consume" : "pass-through")")
controller.start()
print("trusted=\(permission.isTrusted) state=\(controller.state)")

var permissionPoll: Timer?

@MainActor
func updatePermissionPoll() {
    if controller.state == .running {
        permissionPoll?.invalidate()
        permissionPoll = nil
    } else if permissionPoll == nil {
        permissionPoll = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            MainActor.assumeIsolated {
                let before = controller.state
                controller.refresh()
                if controller.state != before { print("state=\(controller.state)") }
                updatePermissionPoll()
            }
        }
    }
}

updatePermissionPoll()
NSApplication.shared.run()
