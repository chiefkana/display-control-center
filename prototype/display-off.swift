import CoreGraphics
import Foundation

typealias ConfigureDisplayEnabled = @convention(c) (CGDisplayConfigRef?, CGDirectDisplayID, Bool) -> CGError

let skyLightPath = "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight"

func loadConfigureDisplayEnabled() -> ConfigureDisplayEnabled {
    guard let symbol = dlsym(dlopen(skyLightPath, RTLD_LAZY), "CGSConfigureDisplayEnabled") else {
        fatalError("CGSConfigureDisplayEnabled not found")
    }
    return unsafeBitCast(symbol, to: ConfigureDisplayEnabled.self)
}

func onlineDisplays() -> [CGDirectDisplayID] {
    var count: UInt32 = 0
    CGGetOnlineDisplayList(0, nil, &count)
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    CGGetOnlineDisplayList(count, &ids, &count)
    return ids
}

func activeDisplayCount() -> UInt32 {
    var count: UInt32 = 0
    CGGetActiveDisplayList(0, nil, &count)
    return count
}

func describe(_ id: CGDirectDisplayID) -> String {
    let kind = CGDisplayIsBuiltin(id) != 0 ? "Main" : "External"
    let state = CGDisplayIsActive(id) != 0 ? "enabled" : "disabled"
    return "\(id)\t\(kind)\t\(CGDisplayPixelsWide(id))x\(CGDisplayPixelsHigh(id))\t\(state)"
}

func printDisplays() {
    onlineDisplays().map(describe).forEach { print($0) }
}

func configure(_ id: CGDirectDisplayID, enabled: Bool) -> CGError {
    var config: CGDisplayConfigRef?
    CGBeginDisplayConfiguration(&config)
    let result = loadConfigureDisplayEnabled()(config, id, enabled)
    guard result == .success else {
        CGCancelDisplayConfiguration(config!)
        return result
    }
    return CGCompleteDisplayConfiguration(config, .forSession)
}

let arguments = Array(CommandLine.arguments.dropFirst())

if arguments.first == "enable", arguments.count == 2, let id = UInt32(arguments[1]) {
    print("enable \(id): \(configure(id, enabled: true).rawValue)")
    exit(0)
}

guard arguments.first == "disable", arguments.count == 3,
      let id = UInt32(arguments[1]), let seconds = UInt32(arguments[2]) else {
    print("usage: display-off disable <display-id> <seconds> | enable <display-id>\n")
    printDisplays()
    exit(0)
}

guard activeDisplayCount() > 1 else {
    print("Refusing: \(id) is the last enabled display")
    exit(1)
}

print("disable \(id): \(configure(id, enabled: false).rawValue)")
sleep(1)
printDisplays()
print("exiting in \(seconds)s, pid \(getpid())")
sleep(seconds)
