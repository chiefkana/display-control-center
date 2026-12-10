import CoreGraphics
import DisplayKernel
import Foundation

private let displayServicesPath = "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices"

private struct DisplayServicesSymbols {
    typealias CanChangeBrightness = @convention(c) (CGDirectDisplayID) -> Bool
    typealias GetBrightness = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    typealias SetBrightness = @convention(c) (CGDirectDisplayID, Float) -> Int32

    let canChangeBrightness: CanChangeBrightness
    let getBrightness: GetBrightness
    let setBrightness: SetBrightness
}

private let displayServicesSymbols: DisplayServicesSymbols? = {
    guard let handle = dlopen(displayServicesPath, RTLD_LAZY),
          let canChange = dlsym(handle, "DisplayServicesCanChangeBrightness"),
          let get = dlsym(handle, "DisplayServicesGetBrightness"),
          let set = dlsym(handle, "DisplayServicesSetBrightness") else { return nil }
    return DisplayServicesSymbols(
        canChangeBrightness: unsafeBitCast(canChange, to: DisplayServicesSymbols.CanChangeBrightness.self),
        getBrightness: unsafeBitCast(get, to: DisplayServicesSymbols.GetBrightness.self),
        setBrightness: unsafeBitCast(set, to: DisplayServicesSymbols.SetBrightness.self)
    )
}()

struct SystemDisplayServicesDriver: DisplayServicesDriver {
    var isAvailable: Bool { displayServicesSymbols != nil }

    func canChangeBrightness(_ id: DisplayID) -> Bool {
        displayServicesSymbols?.canChangeBrightness(id.rawValue) ?? false
    }

    func brightness(of id: DisplayID) -> Float? {
        guard let symbols = displayServicesSymbols else { return nil }
        var value: Float = 0
        guard symbols.getBrightness(id.rawValue, &value) == 0 else { return nil }
        return value
    }

    func setBrightness(_ value: Float, for id: DisplayID) -> Int32 {
        displayServicesSymbols?.setBrightness(id.rawValue, value) ?? -1
    }
}
