import BrightnessKeys

public struct ConsumedKeyTracker: Sendable {
    private var consumedKeys: Set<BrightnessKey> = []

    public init() {}

    public mutating func keyDown(consumed: Bool, key: BrightnessKey) {
        if consumed {
            consumedKeys.insert(key)
        } else {
            consumedKeys.remove(key)
        }
    }

    public mutating func keyUp(of key: BrightnessKey) -> Bool {
        consumedKeys.remove(key) != nil
    }
}
