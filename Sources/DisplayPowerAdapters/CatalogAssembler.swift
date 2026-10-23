import DisplayKernel
import DisplayPower

public struct CatalogAssembler {
    private static let virtualPlaceholderIdentity = DisplayIdentity(vendor: 0x756E6B6E, model: 0x76697274, serial: 0)

    private let memory: KnownDisplayMemory

    public init(memory: KnownDisplayMemory) {
        self.memory = memory
    }

    public func assemble(online: [OnlineDisplaySnapshot], connections: [RegistryConnection]) -> [ConnectedDisplay] {
        let realOnline = online.filter { $0.identity != Self.virtualPlaceholderIdentity }
        let onlineListed = realOnline.map(remembered)
        let offlineListed = connections.compactMap { offlineDisplay(for: $0, online: realOnline) }
        return onlineListed + offlineListed
    }

    private func remembered(_ snapshot: OnlineDisplaySnapshot) -> ConnectedDisplay {
        let known = KnownDisplay(
            identity: snapshot.identity,
            id: snapshot.id,
            name: resolvedName(of: snapshot),
            kind: snapshot.isMain ? .main : .external,
            resolution: Resolution(width: snapshot.width, height: snapshot.height)
        )
        memory.remember(known)
        return ConnectedDisplay(
            id: known.id,
            name: known.name,
            kind: known.kind,
            resolution: known.resolution,
            isInArrangement: snapshot.isActive || snapshot.isInMirrorSet
        )
    }

    private func resolvedName(of snapshot: OnlineDisplaySnapshot) -> String {
        snapshot.name ?? rememberedName(of: snapshot) ?? fallbackName(of: snapshot)
    }

    private func rememberedName(of snapshot: OnlineDisplaySnapshot) -> String? {
        memory.records().first { record in
            snapshot.isMain ? record.kind == .main : record.identity == snapshot.identity
        }?.name
    }

    private func fallbackName(of snapshot: OnlineDisplaySnapshot) -> String {
        snapshot.isMain ? "Main Display" : "Display \(snapshot.id.rawValue)"
    }

    private func offlineDisplay(for connection: RegistryConnection, online: [OnlineDisplaySnapshot]) -> ConnectedDisplay? {
        guard !isOnline(connection, among: online), let known = knownRecord(for: connection) else { return nil }
        return ConnectedDisplay(id: known.id, name: known.name, kind: known.kind, resolution: known.resolution, isInArrangement: false)
    }

    private func isOnline(_ connection: RegistryConnection, among online: [OnlineDisplaySnapshot]) -> Bool {
        online.contains { snapshot in
            connection.isMain ? snapshot.isMain : snapshot.identity == connection.identity
        }
    }

    private func knownRecord(for connection: RegistryConnection) -> KnownDisplay? {
        memory.records().first { record in
            connection.isMain ? record.kind == .main : record.identity == connection.identity
        }
    }
}
