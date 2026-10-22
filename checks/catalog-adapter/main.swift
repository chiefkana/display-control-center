import AppKit
import DisplayPowerAdapters

let catalog = SystemDisplayCatalog()

@MainActor func printCatalog(_ reason: String) {
    print("[\(Date())] \(reason)")
    for display in catalog.connectedDisplays() {
        let state = display.isInArrangement ? "enabled" : "DISABLED"
        print("  id \(display.id.rawValue) \(display.name) \(display.kind) \(display.resolution.width)x\(display.resolution.height) \(state)")
    }
}

let events = DisplayChangeEvents { printCatalog("change event") }
printCatalog("startup")
events.start()
print("Listening. Ctrl-C to quit.")
NSApplication.shared.setActivationPolicy(.prohibited)
NSApplication.shared.run()
