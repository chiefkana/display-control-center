import ColorSync
import CoreGraphics
import DisplayKernel

public struct DisplayIdentityKey: Sendable {
    public typealias Reading = (builtin: Bool, vendor: UInt32, model: UInt32, serial: UInt32, uuid: String?)

    private let read: @Sendable (DisplayID) -> Reading

    public init(read: @escaping @Sendable (DisplayID) -> Reading) {
        self.read = read
    }

    public init() {
        self.init(read: { id in
            (
                builtin: CGDisplayIsBuiltin(id.rawValue) != 0,
                vendor: CGDisplayVendorNumber(id.rawValue),
                model: CGDisplayModelNumber(id.rawValue),
                serial: CGDisplaySerialNumber(id.rawValue),
                uuid: Self.uuidString(of: id)
            )
        })
    }

    public func key(for id: DisplayID) -> String {
        let reading = read(id)
        if reading.builtin { return "builtin" }
        let base = "\(reading.vendor)-\(reading.model)-\(reading.serial)"
        guard reading.serial == 0, let uuid = reading.uuid else { return base }
        return "\(base)-\(uuid)"
    }

    private static func uuidString(of id: DisplayID) -> String? {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(id.rawValue)?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String?
    }
}
