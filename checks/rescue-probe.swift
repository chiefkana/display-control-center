import AppKit
import CoreGraphics
import Foundation
import IOKit

typealias ConfigureDisplayEnabled = @convention(c) (CGDisplayConfigRef?, CGDirectDisplayID, Bool) -> CGError

let configureDisplayEnabled = unsafeBitCast(
    dlsym(dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY), "CGSConfigureDisplayEnabled"),
    to: ConfigureDisplayEnabled.self
)
let start = Date()
let mainID = CGDirectDisplayID(CommandLine.arguments.dropFirst().first.flatMap(UInt32.init) ?? 1)
var rescueStarted = false
var rescued = false

func log(_ text: String) {
    print(String(format: "%7.3fs  ", Date().timeIntervalSince(start)) + text)
    fflush(stdout)
}

func onlineIDs() -> [CGDirectDisplayID] {
    var count: UInt32 = 0
    CGGetOnlineDisplayList(0, nil, &count)
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    CGGetOnlineDisplayList(count, &ids, &count)
    return Array(ids.prefix(Int(count)))
}

struct Identity: Hashable {
    let vendor: UInt32
    let model: UInt32
    let serial: UInt32
}

func identity(of id: CGDirectDisplayID) -> Identity {
    Identity(vendor: CGDisplayVendorNumber(id), model: CGDisplayModelNumber(id), serial: CGDisplaySerialNumber(id))
}

func screenName(of id: CGDirectDisplayID) -> String {
    let key = NSDeviceDescriptionKey("NSScreenNumber")
    let screen = NSScreen.screens.first { ($0.deviceDescription[key] as? NSNumber)?.uint32Value == id }
    return screen?.localizedName ?? "-"
}

func describe(_ id: CGDirectDisplayID) -> String {
    let kind = CGDisplayIsBuiltin(id) != 0 ? "Main" : "Ext"
    let i = identity(of: id)
    let size = "\(CGDisplayPixelsWide(id))x\(CGDisplayPixelsHigh(id))"
    return "\(id):\(kind):active=\(CGDisplayIsActive(id)):\(i.vendor)/\(i.model)/\(i.serial):\(size):'\(screenName(of: id))':physical=\(isPhysical(id))"
}

func isPhysical(_ id: CGDirectDisplayID) -> Bool {
    CGDisplayIsBuiltin(id) != 0 || shimIdentities().contains(identity(of: id))
}

func shimIdentities() -> Set<Identity> {
    var iterator: io_iterator_t = 0
    IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOMobileFramebufferShim"), &iterator)
    defer { IOObjectRelease(iterator) }
    var found: Set<Identity> = []
    while case let service = IOIteratorNext(iterator), service != 0 {
        defer { IOObjectRelease(service) }
        if let product = productAttributes(of: service) { found.insert(shimIdentity(product)) }
    }
    return found
}

func productAttributes(of service: io_registry_entry_t) -> [String: Any]? {
    var unmanaged: Unmanaged<CFMutableDictionary>?
    IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0)
    let properties = unmanaged?.takeRetainedValue() as? [String: Any] ?? [:]
    return (properties["DisplayAttributes"] as? [String: Any])?["ProductAttributes"] as? [String: Any]
}

func shimIdentity(_ product: [String: Any]) -> Identity {
    func number(_ key: String) -> UInt32 { UInt32(truncatingIfNeeded: (product[key] as? NSNumber)?.uint64Value ?? 0) }
    return Identity(vendor: number("LegacyManufacturerID"), model: number("ProductID"), serial: number("SerialNumber"))
}

func shimSummary() -> String {
    var iterator: io_iterator_t = 0
    IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOMobileFramebufferShim"), &iterator)
    defer { IOObjectRelease(iterator) }
    var found: [String] = []
    while case let service = IOIteratorNext(iterator), service != 0 {
        defer { IOObjectRelease(service) }
        found.append(describeShim(service))
    }
    return found.joined(separator: " ")
}

func describeShim(_ service: io_registry_entry_t) -> String {
    var unmanaged: Unmanaged<CFMutableDictionary>?
    IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0)
    let properties = unmanaged?.takeRetainedValue() as? [String: Any] ?? [:]
    let attributes = properties["DisplayAttributes"] as? [String: Any]
    let kind = properties["external"] == nil ? "Main" : "Ext"
    return "\(kind):product=\(attributes?["ProductAttributes"] != nil)"
}

func clamshellClosed() -> Bool {
    let root = IORegistryEntryFromPath(kIOMainPortDefault, "IOService:/IOResources/IOPMrootDomain")
    defer { IOObjectRelease(root) }
    let state = IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)
    return (state?.takeRetainedValue() as? Bool) ?? false
}

func hasActivePhysicalDisplay() -> Bool {
    onlineIDs().contains { CGDisplayIsActive($0) != 0 && isPhysical($0) }
}

func snapshot(_ event: String) {
    log("\(event) | online=[\(onlineIDs().map(describe).joined(separator: " "))] shims=[\(shimSummary())] lid=\(clamshellClosed() ? "closed" : "open")")
}

func tryEnableMain() -> String {
    var config: CGDisplayConfigRef?
    let begin = CGBeginDisplayConfiguration(&config)
    guard begin == .success, let config else { return "begin \(begin.rawValue)" }
    let configure = configureDisplayEnabled(config, mainID, true)
    guard configure == .success else {
        CGCancelDisplayConfiguration(config)
        return "configure \(configure.rawValue)"
    }
    return "complete \(CGCompleteDisplayConfiguration(config, .forSession).rawValue)"
}

func rescueUntilEnabled(attempt: Int = 1) {
    guard !rescued, attempt <= 120 else { return }
    let result = tryEnableMain()
    rescued = result == "complete 0"
    log("  enable \(mainID) attempt \(attempt): \(result)")
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { rescueUntilEnabled(attempt: attempt + 1) }
}

func onEvent(_ event: String) {
    snapshot(event)
    guard !rescueStarted, !hasActivePhysicalDisplay() else { return }
    rescueStarted = true
    log("  no active physical display; rescuing")
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { rescueUntilEnabled() }
}

CGDisplayRegisterReconfigurationCallback({ id, flags, _ in
    onEvent("CG reconfig id=\(id) flags=0x\(String(flags.rawValue, radix: 16))")
}, nil)

let port = IONotificationPortCreate(kIOMainPortDefault)
IONotificationPortSetDispatchQueue(port, .main)

func watch(_ type: String, _ callback: IOServiceMatchingCallback) {
    var iterator: io_iterator_t = 0
    IOServiceAddMatchingNotification(port, type, IOServiceMatching("DCPAVServiceProxy"), callback, nil, &iterator)
    drain(iterator)
}

func drain(_ iterator: io_iterator_t) {
    while case let service = IOIteratorNext(iterator), service != 0 { IOObjectRelease(service) }
}

watch(kIOFirstMatchNotification) { _, iterator in
    drain(iterator)
    onEvent("DCPAVServiceProxy matched")
}
watch(kIOTerminatedNotification) { _, iterator in
    drain(iterator)
    onEvent("DCPAVServiceProxy terminated")
}

let workspace = NSWorkspace.shared.notificationCenter
let workspaceEvents: [Notification.Name] = [
    NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification,
    NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification,
]
for name in workspaceEvents {
    workspace.addObserver(forName: name, object: nil, queue: .main) { _ in onEvent(name.rawValue) }
}

snapshot("start; enables Main \(mainID) once no physical display is active. Ctrl-C to stop.")
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
app.run()
