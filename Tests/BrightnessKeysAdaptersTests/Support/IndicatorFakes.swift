import CoreGraphics
import DisplayKernel
@testable import BrightnessKeysAdapters

@MainActor
final class FakeIndicatorWindow: IndicatorWindowing {
    enum Call: Equatable {
        case show(IndicatorContent, DisplayID)
        case hide(DisplayID)
    }

    private(set) var calls: [Call] = []

    func show(_ content: IndicatorContent, on id: DisplayID) {
        calls.append(.show(content, id))
    }

    func hide(on id: DisplayID) {
        calls.append(.hide(id))
    }
}

@MainActor
final class FakeDisplayFrames: DisplayFrameLookup {
    var frames: [DisplayID: CGRect]

    init(_ frames: [DisplayID: CGRect] = [:]) {
        self.frames = frames
    }

    func frame(of id: DisplayID) -> CGRect? {
        frames[id]
    }
}
