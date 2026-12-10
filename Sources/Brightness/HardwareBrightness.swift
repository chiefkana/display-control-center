import DisplayKernel

@MainActor
public protocol HardwareBrightness {
    func isControllable(_ id: DisplayID) -> Bool
    func level(of id: DisplayID) -> BrightnessLevel?
    func set(_ level: BrightnessLevel, for id: DisplayID) throws
}
