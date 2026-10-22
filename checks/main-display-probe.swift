import AppKit
import CoreGraphics
import Foundation
import IOKit

let start = Date()
var lastState = ""

func log(_ text: String) {
    print(String(format: "%7.3fs  ", Date().timeIntervalSince(start)) + text)
    fflush(stdout)
}

func shimEntries() -> [String] {
    var iterator: io_iterator_t = 0
    IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOMobileFramebufferShim"), &iterator)
    defer { IOObjectRelease(iterator) }
    var found: [String] = []
    while case let service = IOIteratorNext(iterator), service != 0 {
        defer { IOObjectRelease(service) }
        found.append(describeShim(service))
    }
    return found
}

func describeShim(_ service: io_registry_entry_t) -> String {
    var unmanaged: Unmanaged<CFMutableDictionary>?
    IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0)
    let properties = unmanaged?.takeRetainedValue() as? [String: Any] ?? [:]
    let attributes = properties["DisplayAttributes"] as? [String: Any]
    let product = attributes?["ProductAttributes"] as? [String: Any]
    let kind = properties["external"] == nil ? "main" : "ext"
    return "\(kind):\(product?["ProductName"] ?? "none")"
}

func displayList(_ fill: (UInt32, UnsafeMutablePointer<CGDirectDisplayID>?, UnsafeMutablePointer<UInt32>?) -> CGError) -> [CGDirectDisplayID] {
    var count: UInt32 = 0
    _ = fill(0, nil, &count)
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    _ = fill(count, &ids, &count)
    return ids
}

func describeDisplay(_ id: CGDirectDisplayID) -> String {
    let flags = [
        CGDisplayIsBuiltin(id) != 0 ? "builtin" : nil,
        CGDisplayIsMain(id) != 0 ? "cgMain" : nil,
        CGDisplayIsAsleep(id) != 0 ? "asleep" : nil,
        CGDisplayIsInMirrorSet(id) != 0 ? "mirror" : nil,
    ].compactMap { $0 }
    return "\(id)[\(flags.joined(separator: ","))]"
}

func state() -> String {
    let online = displayList { CGGetOnlineDisplayList($0, $1, $2) }
    let active = displayList { CGGetActiveDisplayList($0, $1, $2) }
    return "online=\(online.map(describeDisplay)) active=\(active) shims=\(shimEntries())"
}

func onEvent(_ name: String) {
    lastState = state()
    log("\(name)  \(lastState)")
}

CGDisplayRegisterReconfigurationCallback({ id, flags, _ in
    onEvent("CG reconfig id=\(id) flags=0x\(String(flags.rawValue, radix: 16))")
}, nil)

Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
    if state() != lastState { onEvent("sample") }
}

onEvent("start")
log("read-only; never enables or disables. Ctrl-C to stop.")
NSApplication.shared.run()
