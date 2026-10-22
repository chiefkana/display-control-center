import Foundation

public struct RegistryConnection: Sendable, Hashable {
    public let isMain: Bool
    public let identity: DisplayIdentity

    public init(isMain: Bool, identity: DisplayIdentity) {
        self.isMain = isMain
        self.identity = identity
    }

    public static func parse(shimProperties: [String: Any], isClamshellClosed: Bool) -> RegistryConnection? {
        let isMain = shimProperties["external"] == nil
        let product = (shimProperties["DisplayAttributes"] as? [String: Any])?["ProductAttributes"] as? [String: Any]
        if isMain && isClamshellClosed { return nil }
        guard let product else { return isMain ? RegistryConnection(isMain: true, identity: zeroIdentity) : nil }
        return RegistryConnection(
            isMain: isMain,
            identity: DisplayIdentity(
                vendor: number(product["LegacyManufacturerID"]),
                model: number(product["ProductID"]),
                serial: number(product["SerialNumber"])
            )
        )
    }

    private static let zeroIdentity = DisplayIdentity(vendor: 0, model: 0, serial: 0)

    private static func number(_ value: Any?) -> UInt32 {
        UInt32(truncatingIfNeeded: (value as? NSNumber)?.uint64Value ?? 0)
    }
}
