import DisplayKernel
import Foundation

public final class UserDefaultsKnownDisplayMemory: KnownDisplayMemory {
    private static let key = "knownDisplays"
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func records() -> [KnownDisplay] {
        guard let data = defaults.data(forKey: Self.key),
              let stored = try? JSONDecoder().decode([StoredDisplay].self, from: data) else { return [] }
        return stored.map(\.known)
    }

    public func remember(_ display: KnownDisplay) {
        let current = records()
        guard !current.contains(display) else { return }
        let updated = current.filter { $0.identity != display.identity } + [display]
        guard let data = try? JSONEncoder().encode(updated.map(StoredDisplay.init)) else { return }
        defaults.set(data, forKey: Self.key)
    }
}

private struct StoredDisplay: Codable {
    let vendor: UInt32
    let model: UInt32
    let serial: UInt32
    let id: UInt32
    let name: String
    let isMain: Bool
    let width: Int
    let height: Int

    init(_ display: KnownDisplay) {
        vendor = display.identity.vendor
        model = display.identity.model
        serial = display.identity.serial
        id = display.id.rawValue
        name = display.name
        isMain = display.kind == .main
        width = display.resolution.width
        height = display.resolution.height
    }

    var known: KnownDisplay {
        KnownDisplay(
            identity: DisplayIdentity(vendor: vendor, model: model, serial: serial),
            id: DisplayID(id),
            name: name,
            kind: isMain ? .main : .external,
            resolution: Resolution(width: width, height: height)
        )
    }
}
