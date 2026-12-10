import Brightness
import BrightnessAdapters
import DisplayKernel
import Foundation

func usage() -> Never {
    print("usage: GammaDimmingCheck set <display-id> <percent> | pair <display-id-a> <display-id-b>")
    exit(1)
}

func displayID(_ argument: String) -> DisplayID {
    guard let raw = UInt32(argument) else { usage() }
    return DisplayID(raw)
}

func percent(_ argument: String) -> BrightnessLevel {
    guard let value = Double(argument) else { usage() }
    return BrightnessLevel(value / 100)
}

let arguments = Array(CommandLine.arguments.dropFirst())
let dimmer = MainActor.assumeIsolated { GammaSoftwareDimmer() }

func apply(_ level: BrightnessLevel, to id: DisplayID) {
    do {
        try MainActor.assumeIsolated { try dimmer.apply(level, to: id) }
        print("display \(id.rawValue) at \(Int((level.value * 100).rounded()))%")
    } catch {
        print("display \(id.rawValue) failed: \(error)")
        exit(1)
    }
}

switch arguments.first {
case "set" where arguments.count == 3:
    let id = displayID(arguments[1])
    apply(percent(arguments[2]), to: id)
    sleep(5)
    apply(.full, to: id)
case "pair" where arguments.count == 3:
    let first = displayID(arguments[1])
    let second = displayID(arguments[2])
    apply(BrightnessLevel(0.5), to: first)
    apply(BrightnessLevel(0.3), to: second)
    sleep(5)
    apply(.full, to: first)
    print("first restored, second still dimmed for 5 s")
    sleep(5)
    apply(.full, to: second)
default:
    usage()
}
