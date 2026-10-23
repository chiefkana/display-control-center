import DisplayKernel
import DisplayPower
import DisplayPowerAdapters
import Foundation
import Testing

@Suite struct CatalogAssemblerTests {
    let memory = InMemoryKnownDisplayMemory()
    var assembler: CatalogAssembler { CatalogAssembler(memory: memory) }

    @Test func onlineDisplayIsListedInArrangementAndRemembered() {
        let listed = assembler.assemble(online: [Sample.mainOnline(), Sample.external()], connections: [Sample.mainConnection, Sample.dellConnection()])

        #expect(listed == [
            ConnectedDisplay(id: DisplayID(1), name: "Built-in Retina Display", kind: .main, resolution: Resolution(width: 1512, height: 982), isInArrangement: true),
            ConnectedDisplay(id: DisplayID(4), name: "DELL U2720Q", kind: .external, resolution: Resolution(width: 2560, height: 1440), isInArrangement: true),
        ])
        #expect(Set(memory.records()) == [Sample.knownMain, Sample.knownDell()])
    }

    @Test func onlineDisplayWithoutRegistryConnectionIsStillListedAndRemembered() {
        let listed = assembler.assemble(online: [Sample.external()], connections: [])

        #expect(listed.map(\.id) == [DisplayID(4)])
        #expect(memory.records() == [Sample.knownDell()])
    }

    @Test func connectedAndOnlineDisplayIsListedOnce() {
        let listed = assembler.assemble(online: [Sample.external()], connections: [Sample.dellConnection()])

        #expect(listed.count == 1)
    }

    @Test func disabledExternalIsListedWithCachedIdentityOutsideArrangement() {
        memory.remember(Sample.knownDell())

        let listed = assembler.assemble(online: [], connections: [Sample.dellConnection()])

        #expect(listed == [
            ConnectedDisplay(id: DisplayID(4), name: "DELL U2720Q", kind: .external, resolution: Resolution(width: 2560, height: 1440), isInArrangement: false),
        ])
    }

    @Test func disabledMainIsListedThroughItsMainConnection() {
        memory.remember(Sample.knownMain)

        let listed = assembler.assemble(online: [Sample.external()], connections: [Sample.mainConnection, Sample.dellConnection()])

        let main = listed.first { $0.kind == .main }
        #expect(main == ConnectedDisplay(id: DisplayID(1), name: "Built-in Retina Display", kind: .main, resolution: Resolution(width: 1512, height: 982), isInArrangement: false))
        #expect(listed.count == 2)
    }

    @Test func disabledMainIsListedThroughAZeroIdentityMainConnection() {
        memory.remember(Sample.knownMain)
        let zeroIdentity = DisplayIdentity(vendor: 0, model: 0, serial: 0)

        let listed = assembler.assemble(online: [], connections: [RegistryConnection(isMain: true, identity: zeroIdentity)])

        #expect(listed == [ConnectedDisplay(id: DisplayID(1), name: "Built-in Retina Display", kind: .main, resolution: Resolution(width: 1512, height: 982), isInArrangement: false)])
    }

    @Test func unpluggedDisplayWithKnownRecordIsNotListed() {
        memory.remember(Sample.knownDell())

        let listed = assembler.assemble(online: [Sample.mainOnline()], connections: [Sample.mainConnection])

        #expect(listed.map(\.id) == [DisplayID(1)])
    }

    @Test func connectionWithoutKnownRecordIsSkipped() {
        let listed = assembler.assemble(online: [Sample.mainOnline()], connections: [Sample.mainConnection, Sample.dellConnection()])

        #expect(listed.map(\.id) == [DisplayID(1)])
    }

    @Test func mirroredDisplayCountsAsInArrangement() {
        let mirrored = Sample.external(isActive: false, isInMirrorSet: true)

        let listed = assembler.assemble(online: [mirrored], connections: [Sample.dellConnection()])

        #expect(listed.map(\.isInArrangement) == [true])
    }

    @Test func inactiveUnmirroredOnlineDisplayIsNotInArrangement() {
        let listed = assembler.assemble(online: [Sample.external(isActive: false)], connections: [Sample.dellConnection()])

        #expect(listed.map(\.isInArrangement) == [false])
    }

    @Test func displaysWithSameVendorAndModelButDifferentSerialsStayDistinct() {
        memory.remember(Sample.knownDell(id: 5, identity: Sample.secondDellIdentity))

        let listed = assembler.assemble(
            online: [Sample.external(id: 4)],
            connections: [Sample.dellConnection(), Sample.dellConnection(identity: Sample.secondDellIdentity)]
        )

        #expect(listed.map(\.id).sorted { $0.rawValue < $1.rawValue } == [DisplayID(4), DisplayID(5)])
        #expect(listed.first { $0.id == DisplayID(5) }?.isInArrangement == false)
        #expect(listed.first { $0.id == DisplayID(4) }?.isInArrangement == true)
        #expect(memory.records().count == 2)
    }

    @Test func idStaysStableWhenDisabledDisplayComesBackOnline() {
        let connections = [Sample.dellConnection()]
        _ = assembler.assemble(online: [Sample.external()], connections: connections)
        let whileDisabled = assembler.assemble(online: [], connections: connections)

        let afterEnable = assembler.assemble(online: [Sample.external()], connections: connections)

        #expect(whileDisabled.map(\.id) == [DisplayID(4)])
        #expect(afterEnable.map(\.id) == [DisplayID(4)])
        #expect(afterEnable.map(\.isInArrangement) == [true])
    }

    @Test func disabledDisplayIsListedAfterColdLaunchFromPersistedMemory() {
        let suite = "CatalogAssemblerTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        _ = CatalogAssembler(memory: UserDefaultsKnownDisplayMemory(defaults: defaults))
            .assemble(online: [Sample.external()], connections: [Sample.dellConnection()])
        let afterRelaunch = CatalogAssembler(memory: UserDefaultsKnownDisplayMemory(defaults: defaults))

        let listed = afterRelaunch.assemble(online: [], connections: [Sample.dellConnection()])

        #expect(listed.map(\.id) == [DisplayID(4)])
        #expect(listed.map(\.isInArrangement) == [false])
    }

    @Test func namelessSnapshotOfRememberedDisplayKeepsItsRememberedName() {
        memory.remember(Sample.knownDell())

        let listed = assembler.assemble(online: [Sample.external(name: nil)], connections: [Sample.dellConnection()])

        #expect(listed.map(\.name) == ["DELL U2720Q"])
    }

    @Test func namelessSnapshotDoesNotOverwriteRememberedName() {
        memory.remember(Sample.knownDell())

        _ = assembler.assemble(online: [Sample.external(name: nil)], connections: [Sample.dellConnection()])

        #expect(memory.records() == [Sample.knownDell()])
    }

    @Test func namelessNeverSeenExternalIsListedByItsID() {
        let listed = assembler.assemble(online: [Sample.external(name: nil)], connections: [])

        #expect(listed.map(\.name) == ["Display 4"])
    }

    @Test func namelessMainWithoutRecordIsListedAsMainDisplay() {
        let listed = assembler.assemble(online: [Sample.mainOnline(name: nil)], connections: [])

        #expect(listed.map(\.name) == ["Main Display"])
    }

    @Test func namelessMainTakesRememberedMainName() {
        memory.remember(Sample.knownMain)

        let listed = assembler.assemble(online: [Sample.mainOnline(name: nil)], connections: [Sample.mainConnection])

        #expect(listed.map(\.name) == ["Built-in Retina Display"])
    }

    @Test func placeholderAppearingAfterUnplugLeavesOnlyDisabledMainListed() {
        memory.remember(Sample.knownMain)

        let listed = assembler.assemble(online: [Sample.placeholder()], connections: [Sample.zeroIdentityMainConnection])

        #expect(listed == [ConnectedDisplay(id: DisplayID(1), name: "Built-in Retina Display", kind: .main, resolution: Resolution(width: 1512, height: 982), isInArrangement: false)])
    }

    @Test func placeholderIsNeverRemembered() {
        memory.remember(Sample.knownMain)

        _ = assembler.assemble(online: [Sample.placeholder()], connections: [Sample.zeroIdentityMainConnection])

        #expect(memory.records() == [Sample.knownMain])
    }

    @Test func namedSnapshotUpdatesRememberedName() {
        memory.remember(Sample.knownDell())

        let listed = assembler.assemble(online: [Sample.external(name: "DELL Renamed")], connections: [Sample.dellConnection()])

        #expect(listed.map(\.name) == ["DELL Renamed"])
        #expect(memory.records().map(\.name) == ["DELL Renamed"])
    }
}
