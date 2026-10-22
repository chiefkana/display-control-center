import DisplayPowerAdapters
import Testing

@Suite struct RegistryConnectionParseTests {
    private let zeroIdentity = DisplayIdentity(vendor: 0, model: 0, serial: 0)

    private func externalProperties() -> [String: Any] {
        [
            "external": 1,
            "DisplayAttributes": [
                "ProductAttributes": ["LegacyManufacturerID": 4268, "ProductID": 41000, "SerialNumber": 111]
            ],
        ]
    }

    @Test func mainShimWithoutProductAttributesYieldsAMainConnectionWithZeroIdentity() {
        let connection = RegistryConnection.parse(shimProperties: [:], isClamshellClosed: false)

        #expect(connection == RegistryConnection(isMain: true, identity: zeroIdentity))
    }

    @Test func mainShimWithProductAttributesYieldsAMainConnection() {
        let properties: [String: Any] = [
            "DisplayAttributes": ["ProductAttributes": ["LegacyManufacturerID": 1552, "ProductID": 1, "SerialNumber": 0]]
        ]

        let connection = RegistryConnection.parse(shimProperties: properties, isClamshellClosed: false)

        #expect(connection?.isMain == true)
    }

    @Test func mainShimYieldsNoConnectionWhileTheClamshellIsClosed() {
        #expect(RegistryConnection.parse(shimProperties: [:], isClamshellClosed: true) == nil)
    }

    @Test func externalShimYieldsItsIdentityFromProductAttributes() {
        let connection = RegistryConnection.parse(shimProperties: externalProperties(), isClamshellClosed: false)

        #expect(connection == RegistryConnection(isMain: false, identity: DisplayIdentity(vendor: 4268, model: 41000, serial: 111)))
    }

    @Test func externalShimStillYieldsAConnectionWhileTheClamshellIsClosed() {
        let connection = RegistryConnection.parse(shimProperties: externalProperties(), isClamshellClosed: true)

        #expect(connection?.isMain == false)
    }

    @Test func externalShimWithoutProductAttributesYieldsNoConnection() {
        let connection = RegistryConnection.parse(shimProperties: ["external": 1], isClamshellClosed: false)

        #expect(connection == nil)
    }
}
