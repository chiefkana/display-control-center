import CoreGraphics
import Foundation
import IOKit

let start = Date()
var lastState = ""

func log(_ text: String) {
    print(String(format: "%7.3fs  ", Date().timeIntervalSince(start)) + text)
    fflush(stdout)
}

func productAttributes(of service: io_registry_entry_t) -> [String: Any]? {
    var unmanaged: Unmanaged<CFMutableDictionary>?
    IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0)
    let properties = unmanaged?.takeRetainedValue() as? [String: Any]
    let attributes = properties?["DisplayAttributes"] as? [String: Any]
    return attributes?["ProductAttributes"] as? [String: Any]
}

func externalProducts() -> [String] {
    var iterator: io_iterator_t = 0
    IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOMobileFramebufferShim"), &iterator)
    defer { IOObjectRelease(iterator) }
    var found: [String] = []
    while case let service = IOIteratorNext(iterator), service != 0 {
        defer { IOObjectRelease(service) }
        guard IORegistryEntryCreateCFProperty(service, "external" as CFString, kCFAllocatorDefault, 0) != nil,
              let product = productAttributes(of: service) else { continue }
        found.append("\(product["ProductName"] ?? "?") \(product["LegacyManufacturerID"] ?? "-")/\(product["ProductID"] ?? "-")/\(product["SerialNumber"] ?? "-")")
    }
    return found
}

func state() -> String {
    "externals=\(externalProducts()) online4=\(CGDisplayIsOnline(4)) active4=\(CGDisplayIsActive(4))"
}

func onEvent(_ name: String) {
    lastState = state()
    log("\(name)  \(lastState)")
}

func sampleChanges(remaining: Int = 150) {
    guard remaining > 0 else { return log("sampling done") }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
        let current = state()
        if current != lastState { onEvent("sample") }
        sampleChanges(remaining: remaining - 1)
    }
}

CGDisplayRegisterReconfigurationCallback({ id, flags, _ in
    onEvent("CG reconfig id=\(id) flags=0x\(String(flags.rawValue, radix: 16))")
}, nil)

let port = IONotificationPortCreate(kIOMainPortDefault)
IONotificationPortSetDispatchQueue(port, .main)

func drain(_ iterator: io_iterator_t) {
    while case let service = IOIteratorNext(iterator), service != 0 { IOObjectRelease(service) }
}

func watch(_ type: String, _ callback: IOServiceMatchingCallback) {
    var iterator: io_iterator_t = 0
    IOServiceAddMatchingNotification(port, type, IOServiceMatching("DCPAVServiceProxy"), callback, nil, &iterator)
    drain(iterator)
}

watch(kIOFirstMatchNotification) { _, iterator in
    drain(iterator)
    onEvent("DCPAVServiceProxy matched")
    sampleChanges()
}
watch(kIOTerminatedNotification) { _, iterator in
    drain(iterator)
    onEvent("DCPAVServiceProxy terminated")
    sampleChanges()
}

onEvent("start")
log("read-only; never enables or disables. Ctrl-C to stop.")
dispatchMain()
