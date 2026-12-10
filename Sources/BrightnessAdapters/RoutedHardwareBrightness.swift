import Brightness
import DisplayKernel

@MainActor
public final class RoutedHardwareBrightness: HardwareBrightness {
    private let main: HardwareBrightness
    private let external: HardwareBrightness

    public init(main: HardwareBrightness, external: HardwareBrightness) {
        self.main = main
        self.external = external
    }

    public func isControllable(_ id: DisplayID) -> Bool {
        main.isControllable(id) || external.isControllable(id)
    }

    public func level(of id: DisplayID) -> BrightnessLevel? {
        adapter(for: id)?.level(of: id)
    }

    public func set(_ level: BrightnessLevel, for id: DisplayID) throws {
        guard let adapter = adapter(for: id) else { throw BrightnessError.notControllable }
        try adapter.set(level, for: id)
    }

    private func adapter(for id: DisplayID) -> HardwareBrightness? {
        if main.isControllable(id) { return main }
        return external.isControllable(id) ? external : nil
    }
}
