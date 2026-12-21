import CoreGraphics
import DisplayKernel
import Foundation

private let displayServicesPath = "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices"

private struct DisplayServicesSymbols: Sendable {
    typealias CanChangeBrightness = @convention(c) (CGDirectDisplayID) -> Bool
    typealias GetBrightness = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    typealias SetBrightness = @convention(c) (CGDirectDisplayID, Float) -> Int32

    let canChangeBrightness: CanChangeBrightness
    let getBrightness: GetBrightness
    let setBrightness: SetBrightness

    static func load(lookup: (String) -> UnsafeMutableRawPointer?) -> DisplayServicesSymbols? {
        guard let canChange = lookup("DisplayServicesCanChangeBrightness"),
              let get = lookup("DisplayServicesGetBrightness"),
              let set = lookup("DisplayServicesSetBrightnessSmooth") ?? lookup("DisplayServicesSetBrightness")
        else { return nil }
        return DisplayServicesSymbols(
            canChangeBrightness: unsafeBitCast(canChange, to: CanChangeBrightness.self),
            getBrightness: unsafeBitCast(get, to: GetBrightness.self),
            setBrightness: unsafeBitCast(set, to: SetBrightness.self)
        )
    }
}

private let displayServicesSymbols: DisplayServicesSymbols? = {
    guard let handle = dlopen(displayServicesPath, RTLD_LAZY) else { return nil }
    return DisplayServicesSymbols.load { dlsym(handle, $0) }
}()

struct SystemDisplayServicesDriver: DisplayServicesDriver {
    private let symbols: DisplayServicesSymbols?

    init() {
        symbols = displayServicesSymbols
    }

    init(lookup: (String) -> UnsafeMutableRawPointer?) {
        symbols = DisplayServicesSymbols.load(lookup: lookup)
    }

    var isAvailable: Bool { symbols != nil }

    func canChangeBrightness(_ id: DisplayID) -> Bool {
        symbols?.canChangeBrightness(id.rawValue) ?? false
    }

    func brightness(of id: DisplayID) -> Float? {
        guard let symbols else { return nil }
        var value: Float = 0
        guard symbols.getBrightness(id.rawValue, &value) == 0 else { return nil }
        return value
    }

    func setBrightness(_ value: Float, for id: DisplayID) -> Int32 {
        symbols?.setBrightness(id.rawValue, value) ?? -1
    }
}
