import Foundation
import IOKit

public struct IORegistryConnectionReader {
    public init() {}

    public func connections() -> [RegistryConnection] {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOMobileFramebufferShim"), &iterator) == KERN_SUCCESS else { return [] }
        defer { IOObjectRelease(iterator) }
        var found: [RegistryConnection] = []
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            if let connection = Self.connection(of: service) { found.append(connection) }
        }
        return found
    }

    private static func connection(of service: io_registry_entry_t) -> RegistryConnection? {
        var unmanaged: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let properties = unmanaged?.takeRetainedValue() as? [String: Any],
              let attributes = properties["DisplayAttributes"] as? [String: Any],
              let product = attributes["ProductAttributes"] as? [String: Any] else { return nil }
        return RegistryConnection(
            isMain: properties["external"] == nil,
            identity: DisplayIdentity(
                vendor: number(product["LegacyManufacturerID"]),
                model: number(product["ProductID"]),
                serial: number(product["SerialNumber"])
            )
        )
    }

    private static func number(_ value: Any?) -> UInt32 {
        UInt32(truncatingIfNeeded: (value as? NSNumber)?.uint64Value ?? 0)
    }
}
