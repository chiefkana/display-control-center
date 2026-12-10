import Brightness
import BrightnessAdapters
import CoreGraphics
import DisplayKernel
import Foundation

func onlineDisplayIDs() -> [DisplayID] {
    var ids = [CGDirectDisplayID](repeating: 0, count: 16)
    var count: UInt32 = 0
    CGGetOnlineDisplayList(UInt32(ids.count), &ids, &count)
    return ids.prefix(Int(count)).map { DisplayID($0) }
}

@MainActor func describe(_ id: DisplayID, _ brightness: DDCBrightness) -> String {
    guard case let .supported(maximum, current)? = brightness.probeResult(for: id) else { return "display \(id.rawValue): unsupported" }
    let percent = Int((Double(current) / Double(maximum) * 100).rounded())
    return "display \(id.rawValue): supported max=\(maximum) current=\(current) (\(percent)%)"
}

func usage() -> Never {
    print("usage: DDCBrightnessCheck list | set <display-id> <percent> | burst <display-id> | watch <display-id> | idle")
    exit(1)
}

func displayID(_ argument: String?) -> DisplayID {
    guard let argument, let raw = UInt32(argument) else { usage() }
    return DisplayID(raw)
}

@MainActor func watch(_ id: DisplayID, _ brightness: DDCBrightness) async throws -> Never {
    Task { @MainActor in
        while (try? await Task.sleep(for: .seconds(5))) != nil {
            await brightness.probe([id])
            print(describe(id, brightness))
        }
    }
    var step = 0
    while true {
        let level = [0.3, 0.7][step % 2]
        do {
            try brightness.set(BrightnessLevel(level), for: id)
            print("set display \(id.rawValue) to \(Int(level * 100))%")
        } catch {
            print("set skipped on display \(id.rawValue): \(error)")
        }
        step += 1
        try await Task.sleep(for: .seconds(2))
    }
}

let arguments = Array(CommandLine.arguments.dropFirst())
guard let command = arguments.first else { usage() }

let brightness = DDCBrightness { id, error in print("write failed on display \(id.rawValue): \(error)") }
let displays = onlineDisplayIDs()
await brightness.probe(displays)

switch command {
case "list":
    displays.forEach { print(describe($0, brightness)) }
case "set":
    guard arguments.count == 3, let percent = Double(arguments[2]) else { usage() }
    let id = displayID(arguments[1])
    try brightness.set(BrightnessLevel(percent / 100), for: id)
    try await Task.sleep(for: .seconds(1))
    print("set display \(id.rawValue) to \(percent)%")
case "burst":
    guard arguments.count == 2 else { usage() }
    let id = displayID(arguments[1])
    for step in 1...20 {
        try brightness.set(BrightnessLevel(Double(step) / 25), for: id)
        try await Task.sleep(for: .milliseconds(10))
    }
    try await Task.sleep(for: .seconds(1))
    print("burst done on display \(id.rawValue), final 80%")
case "watch":
    guard arguments.count == 2 else { usage() }
    try await watch(displayID(arguments[1]), brightness)
case "idle":
    displays.forEach { print(describe($0, brightness)) }
    print("idle for 60 s with no timers; pid \(getpid())")
    sleep(60)
    print("idle done")
default:
    usage()
}
