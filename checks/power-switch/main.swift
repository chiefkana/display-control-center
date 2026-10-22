import CoreGraphics
import DisplayKernel
import DisplayPowerAdapters
import Foundation

func activeDisplayCount() -> UInt32 {
    var count: UInt32 = 0
    CGGetActiveDisplayList(0, nil, &count)
    return count
}

func fail(_ message: String) -> Never {
    print(message)
    exit(1)
}

let arguments = Array(CommandLine.arguments.dropFirst())
guard arguments.count == 2, let rawID = UInt32(arguments[1]), ["enable", "disable"].contains(arguments[0]) else {
    fail("usage: PowerSwitchCheck disable <display-id> | enable <display-id>")
}

let id = DisplayID(rawID)
let powerSwitch = MainActor.assumeIsolated { SkyLightPowerSwitch() }

do {
    if arguments[0] == "disable" {
        guard activeDisplayCount() > 1 else { fail("Refusing: \(rawID) is the last enabled display") }
        try MainActor.assumeIsolated { try powerSwitch.disable(id) }
    } else {
        try MainActor.assumeIsolated { try powerSwitch.enable(id) }
    }
    print("\(arguments[0]) \(rawID): ok")
} catch {
    fail("\(arguments[0]) \(rawID) failed: \(error)")
}
