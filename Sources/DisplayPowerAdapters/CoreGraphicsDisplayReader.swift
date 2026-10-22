import AppKit
import CoreGraphics
import DisplayKernel

@MainActor
public struct CoreGraphicsDisplayReader {
    public init() {}

    public func onlineDisplays() -> [OnlineDisplaySnapshot] {
        let names = Self.screenNames()
        return Self.onlineIDs().map { snapshot(of: $0, names: names) }
    }

    private func snapshot(of id: CGDirectDisplayID, names: [CGDirectDisplayID: String]) -> OnlineDisplaySnapshot {
        let isMain = CGDisplayIsBuiltin(id) != 0
        return OnlineDisplaySnapshot(
            id: DisplayID(id),
            isMain: isMain,
            isActive: CGDisplayIsActive(id) != 0,
            isInMirrorSet: CGDisplayIsInMirrorSet(id) != 0,
            identity: DisplayIdentity(vendor: CGDisplayVendorNumber(id), model: CGDisplayModelNumber(id), serial: CGDisplaySerialNumber(id)),
            name: names[id] ?? (isMain ? "Main Display" : "Display \(id)"),
            width: CGDisplayPixelsWide(id),
            height: CGDisplayPixelsHigh(id)
        )
    }

    private static func onlineIDs() -> [CGDirectDisplayID] {
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &count) == .success else { return [] }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetOnlineDisplayList(count, &ids, &count) == .success else { return [] }
        return Array(ids.prefix(Int(count)))
    }

    private static func screenNames() -> [CGDirectDisplayID: String] {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        let pairs = NSScreen.screens.compactMap { screen -> (CGDirectDisplayID, String)? in
            guard let number = screen.deviceDescription[key] as? NSNumber else { return nil }
            return (number.uint32Value, screen.localizedName)
        }
        return Dictionary(pairs, uniquingKeysWith: { first, _ in first })
    }
}
