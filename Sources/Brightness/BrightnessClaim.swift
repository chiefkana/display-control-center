public struct BrightnessClaim: Sendable, Hashable {
    public let own: BrightnessLevel
    public let app: BrightnessLevel

    public init(own: BrightnessLevel, app: BrightnessLevel) {
        self.own = own
        self.app = app
    }
}
