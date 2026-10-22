import Testing
import DisplayKernel
import DisplayPower

@Test func targetsLink() {
    let id = DisplayID(1)
    #expect(id == DisplayID(1))
    #expect(Resolution(width: 1, height: 2).height == 2)
    #expect(DisplayKind.main != .external)
}
