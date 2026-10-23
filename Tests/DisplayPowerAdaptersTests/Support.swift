import DisplayKernel
import DisplayPower
import DisplayPowerAdapters

final class InMemoryKnownDisplayMemory: KnownDisplayMemory {
    private var stored: [KnownDisplay] = []

    func records() -> [KnownDisplay] { stored }

    func remember(_ display: KnownDisplay) {
        guard let index = stored.firstIndex(where: { $0.identity == display.identity }) else { return stored.append(display) }
        stored[index] = display
    }
}

enum Sample {
    static let mainIdentity = DisplayIdentity(vendor: 1552, model: 40000, serial: 0)
    static let dellIdentity = DisplayIdentity(vendor: 4268, model: 41000, serial: 111)
    static let secondDellIdentity = DisplayIdentity(vendor: 4268, model: 41000, serial: 222)
    static let registryMainIdentity = DisplayIdentity(vendor: 1552, model: 1, serial: 0)

    static func mainOnline(isActive: Bool = true, name: String? = "Built-in Retina Display") -> OnlineDisplaySnapshot {
        OnlineDisplaySnapshot(id: DisplayID(1), isMain: true, isActive: isActive, isInMirrorSet: false, identity: mainIdentity, name: name, width: 1512, height: 982)
    }

    static func external(id: UInt32 = 4, identity: DisplayIdentity = dellIdentity, name: String? = "DELL U2720Q", isActive: Bool = true, isInMirrorSet: Bool = false) -> OnlineDisplaySnapshot {
        OnlineDisplaySnapshot(id: DisplayID(id), isMain: false, isActive: isActive, isInMirrorSet: isInMirrorSet, identity: identity, name: name, width: 2560, height: 1440)
    }

    static let placeholderIdentity = DisplayIdentity(vendor: 0x756E6B6E, model: 0x76697274, serial: 0)

    static func placeholder(id: UInt32 = 7) -> OnlineDisplaySnapshot {
        OnlineDisplaySnapshot(id: DisplayID(id), isMain: false, isActive: true, isInMirrorSet: false, identity: placeholderIdentity, name: nil, width: 1920, height: 1080)
    }

    static let zeroIdentityMainConnection = RegistryConnection(isMain: true, identity: DisplayIdentity(vendor: 0, model: 0, serial: 0))

    static let mainConnection = RegistryConnection(isMain: true, identity: registryMainIdentity)

    static func dellConnection(identity: DisplayIdentity = dellIdentity) -> RegistryConnection {
        RegistryConnection(isMain: false, identity: identity)
    }

    static func knownDell(id: UInt32 = 4, identity: DisplayIdentity = dellIdentity) -> KnownDisplay {
        KnownDisplay(identity: identity, id: DisplayID(id), name: "DELL U2720Q", kind: .external, resolution: Resolution(width: 2560, height: 1440))
    }

    static let knownMain = KnownDisplay(identity: mainIdentity, id: DisplayID(1), name: "Built-in Retina Display", kind: .main, resolution: Resolution(width: 1512, height: 982))
}
