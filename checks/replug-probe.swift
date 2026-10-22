import CoreGraphics
import Foundation
import IOKit

typealias ConfigureDisplayEnabled = @convention(c) (CGDisplayConfigRef?, CGDirectDisplayID, Bool) -> CGError

let configureDisplayEnabled = unsafeBitCast(
    dlsym(dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY), "CGSConfigureDisplayEnabled"),
    to: ConfigureDisplayEnabled.self
)
let start = Date()
let target = CGDirectDisplayID(CommandLine.arguments.dropFirst().first.flatMap(UInt32.init) ?? 4)
var enabled = false
var sawUnplug = false

func log(_ text: String) {
    print(String(format: "%7.3fs  ", Date().timeIntervalSince(start)) + text)
    fflush(stdout)
}

func tryEnable() -> String {
    var config: CGDisplayConfigRef?
    let begin = CGBeginDisplayConfiguration(&config)
    guard begin == .success, let config else { return "begin \(begin.rawValue)" }
    let configure = configureDisplayEnabled(config, target, true)
    guard configure == .success else {
        CGCancelDisplayConfiguration(config)
        return "configure \(configure.rawValue)"
    }
    return "complete \(CGCompleteDisplayConfiguration(config, .forSession).rawValue)"
}

func onEvent(_ name: String, noisy: Bool = false) {
    guard !noisy || (sawUnplug && !enabled) else { return }
    guard !enabled else { return }
    let active = CGDisplayIsActive(target) != 0
    log("\(name)  online=\(CGDisplayIsOnline(target)) active=\(active)")
    guard sawUnplug, !enabled, !active else { return }
    let result = tryEnable()
    enabled = result == "complete 0"
    log("  enable \(target): \(result)")
}

CGDisplayRegisterReconfigurationCallback({ id, flags, _ in
    onEvent("CG reconfig id=\(id) flags=0x\(String(flags.rawValue, radix: 16))")
}, nil)

let port = IONotificationPortCreate(kIOMainPortDefault)
IONotificationPortSetDispatchQueue(port, .main)

func watch(_ className: String, _ type: String, _ callback: IOServiceMatchingCallback) {
    var iterator: io_iterator_t = 0
    IOServiceAddMatchingNotification(port, type, IOServiceMatching(className), callback, nil, &iterator)
    while case let service = IOIteratorNext(iterator), service != 0 { IOObjectRelease(service) }
}

func drain(_ iterator: io_iterator_t) {
    while case let service = IOIteratorNext(iterator), service != 0 { IOObjectRelease(service) }
}

func retryUntilEnabled(attempt: Int = 1) {
    guard !enabled, attempt <= 200 else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
        onEvent("retry \(attempt)")
        retryUntilEnabled(attempt: attempt + 1)
    }
}

watch("DCPAVServiceProxy", kIOFirstMatchNotification) { _, iterator in
    drain(iterator)
    onEvent("DCPAVServiceProxy matched")
    if sawUnplug { retryUntilEnabled() }
}
watch("DCPAVServiceProxy", kIOTerminatedNotification) { _, iterator in
    drain(iterator)
    sawUnplug = true
    onEvent("DCPAVServiceProxy terminated")
}

var shims: io_iterator_t = 0
IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOMobileFramebufferShim"), &shims)
var interests: [io_object_t] = []
while case let service = IOIteratorNext(shims), service != 0 {
    var notification: io_object_t = 0
    IOServiceAddInterestNotification(port, service, kIOGeneralInterest, { _, _, type, _ in
        onEvent("Shim interest 0x\(String(type, radix: 16))", noisy: true)
    }, nil, &notification)
    interests.append(notification)
}

log("watching display \(target); enables it only after an unplug. Unplug and replug now. Ctrl-C to stop.")
dispatchMain()
