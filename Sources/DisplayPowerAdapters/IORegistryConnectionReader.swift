import Foundation
import IOKit

public struct IORegistryConnectionReader {
    public init() {}

    public func connections() -> [RegistryConnection] {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOMobileFramebufferShim"), &iterator) == KERN_SUCCESS else { return [] }
        defer { IOObjectRelease(iterator) }
        let clamshellClosed = Self.isClamshellClosed()
        var found: [RegistryConnection] = []
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            if let connection = Self.connection(of: service, isClamshellClosed: clamshellClosed) { found.append(connection) }
        }
        return found
    }

    private static func connection(of service: io_registry_entry_t, isClamshellClosed: Bool) -> RegistryConnection? {
        var unmanaged: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let properties = unmanaged?.takeRetainedValue() as? [String: Any] else { return nil }
        return RegistryConnection.parse(shimProperties: properties, isClamshellClosed: isClamshellClosed)
    }

    private static func isClamshellClosed() -> Bool {
        let root = IORegistryEntryFromPath(kIOMainPortDefault, "IOService:/IOResources/IOPMrootDomain")
        guard root != 0 else { return false }
        defer { IOObjectRelease(root) }
        let state = IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)
        return (state?.takeRetainedValue() as? Bool) ?? false
    }
}
