import DisplayKernel
import DisplayPowerAdapters
import Testing

@Suite struct InMemoryDisabledDisplayMemoryTests {
    private let first = DisplayID(1)
    private let second = DisplayID(2)

    @Test func rememberedIDsAreListedOldestFirst() {
        let memory = InMemoryDisabledDisplayMemory()

        memory.remember(first)
        memory.remember(second)

        #expect(memory.disabledIDs() == [first, second])
    }

    @Test func rememberingAnExistingIDMovesItToTheEndWithoutDuplicating() {
        let memory = InMemoryDisabledDisplayMemory()
        memory.remember(first)
        memory.remember(second)

        memory.remember(first)

        #expect(memory.disabledIDs() == [second, first])
    }

    @Test func forgottenIDIsNoLongerListed() {
        let memory = InMemoryDisabledDisplayMemory()
        memory.remember(first)
        memory.remember(second)

        memory.forget(first)

        #expect(memory.disabledIDs() == [second])
    }
}
