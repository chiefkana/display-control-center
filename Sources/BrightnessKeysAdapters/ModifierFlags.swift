public struct ModifierFlags: Sendable, Hashable {
    public var option: Bool
    public var shift: Bool

    public init(option: Bool = false, shift: Bool = false) {
        self.option = option
        self.shift = shift
    }
}
