import DisplayKernel

@MainActor
public protocol IndicatorWindowing {
    func show(_ content: IndicatorContent, on id: DisplayID)
    func hide(on id: DisplayID)
}
