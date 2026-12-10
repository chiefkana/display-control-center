import Brightness
import BrightnessAdapters
import CoreGraphics
import DisplayKernel
import Foundation

func fail(_ message: String) -> Never {
    print(message)
    exit(1)
}

func activeDisplayIDs() -> [DisplayID] {
    var ids = [CGDirectDisplayID](repeating: 0, count: 16)
    var count: UInt32 = 0
    CGGetActiveDisplayList(UInt32(ids.count), &ids, &count)
    return ids.prefix(Int(count)).map { DisplayID($0) }
}

let brightness = MainActor.assumeIsolated {
    DisplayServicesBrightness { CGDisplayIsBuiltin($0.rawValue) != 0 }
}

let controllable = MainActor.assumeIsolated {
    activeDisplayIDs().first { brightness.isControllable($0) }
}

guard let main = controllable else { fail("no controllable display") }
guard let original = MainActor.assumeIsolated({ brightness.level(of: main) }) else { fail("cannot read the level of display \(main.rawValue)") }

print("display \(main.rawValue): level \(original.value)")

do {
    try MainActor.assumeIsolated { try brightness.set(BrightnessLevel(0.5), for: main) }
    print("set 0.5; waiting 3 s")
    Thread.sleep(forTimeInterval: 3)
    try MainActor.assumeIsolated { try brightness.set(original, for: main) }
    print("restored \(original.value)")
} catch {
    try? MainActor.assumeIsolated { try brightness.set(original, for: main) }
    fail("failed: \(error)")
}
