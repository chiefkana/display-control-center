import DisplayPowerAdapters
import Testing

@MainActor
final class ManualScheduler: SettleScheduler {
    private final class Entry: ScheduledWork {
        let due: Duration
        let work: @MainActor () -> Void
        var isCancelled = false
        init(due: Duration, work: @escaping @MainActor () -> Void) { self.due = due; self.work = work }
        func cancel() { isCancelled = true }
    }

    private var entries: [Entry] = []
    private var now: Duration = .zero
    var runsCancelledWork = false

    var pendingCount: Int { entries.filter { !$0.isCancelled }.count }

    func schedule(after delay: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledWork {
        let entry = Entry(due: now + delay, work: work)
        entries.append(entry)
        return entry
    }

    func advance(by elapsed: Duration) {
        let target = now + elapsed
        while let next = entries.filter({ (runsCancelledWork || !$0.isCancelled) && $0.due <= target }).min(by: { $0.due < $1.due }) {
            now = next.due
            entries.removeAll { $0 === next }
            next.work()
        }
        now = target
        entries.removeAll { $0.isCancelled }
    }

    func tick(_ count: Int = 1) {
        for _ in 0..<count { advance(by: RegistrySettleWatch.sampleInterval) }
    }
}

@MainActor
final class RegistryScript {
    var connections: [RegistryConnection]
    private(set) var readCount = 0

    init(_ connections: [RegistryConnection]) { self.connections = connections }

    func read() -> [RegistryConnection] {
        readCount += 1
        return connections
    }
}

@MainActor
@Suite struct RegistrySettleWatchTests {
    let scheduler = ManualScheduler()
    let script = RegistryScript([Sample.mainConnection])
    let counter = ChangeCounter()

    final class ChangeCounter {
        var value = 0
    }

    func makeWatch() -> RegistrySettleWatch {
        RegistrySettleWatch(readConnections: { [script] in script.read() }, scheduler: scheduler, handler: { [counter] in counter.value += 1 })
    }

    @Test func replugListsTheDellWhenItsRegistryEntryAppearsSecondsAfterTheEvent() {
        let watch = makeWatch()
        watch.trigger()
        scheduler.tick(17)
        #expect(counter.value == 0)

        script.connections = [Sample.mainConnection, Sample.dellConnection()]
        scheduler.tick()

        #expect(counter.value == 1)
    }

    @Test func unplugDropsTheDellWhenItsRegistryEntryVanishesAfterTheEvent() {
        script.connections = [Sample.mainConnection, Sample.dellConnection()]
        let watch = makeWatch()
        watch.trigger()
        scheduler.tick()
        #expect(counter.value == 0)

        script.connections = [Sample.mainConnection]
        scheduler.tick()

        #expect(counter.value == 1)
    }

    @Test func unchangedRegistryNeverNotifiesAndSchedulesNothingAfterTheWindow() {
        let watch = makeWatch()
        watch.trigger()
        let readsAtTrigger = script.readCount

        scheduler.advance(by: RegistrySettleWatch.windowLength)

        #expect(counter.value == 0)
        #expect(script.readCount - readsAtTrigger == 40)
        #expect(scheduler.pendingCount == 0)
        scheduler.advance(by: .seconds(60))
        #expect(script.readCount - readsAtTrigger == 40)
    }

    @Test func retriggerRestartsTheWindowWithoutRunningTwoAtOnce() {
        let watch = makeWatch()
        watch.trigger()
        scheduler.advance(by: .seconds(5))

        watch.trigger()
        #expect(scheduler.pendingCount == 1)
        let readsAtRetrigger = script.readCount

        scheduler.advance(by: .milliseconds(9750))
        #expect(scheduler.pendingCount == 1)
        scheduler.advance(by: .milliseconds(250))

        #expect(scheduler.pendingCount == 0)
        #expect(script.readCount - readsAtRetrigger == 40)
    }

    @Test func samplingStopsAfterOneUnchangedReadFollowingAChange() {
        let watch = makeWatch()
        watch.trigger()
        scheduler.tick(2)
        script.connections = [Sample.mainConnection, Sample.dellConnection()]

        scheduler.tick()
        #expect(counter.value == 1)
        #expect(scheduler.pendingCount == 1)

        scheduler.tick()
        #expect(scheduler.pendingCount == 0)
        #expect(counter.value == 1)
    }

    @Test func eachFurtherChangeBeforeStabilisingNotifiesAgain() {
        let watch = makeWatch()
        watch.trigger()
        script.connections = [Sample.mainConnection, Sample.dellConnection()]
        scheduler.tick()
        script.connections = [Sample.mainConnection, Sample.dellConnection(), Sample.dellConnection(identity: Sample.secondDellIdentity)]
        scheduler.tick()

        #expect(counter.value == 2)
    }

    @Test func cancelLeavesNothingPendingAndStopsReading() {
        let watch = makeWatch()
        watch.trigger()
        let readsAtTrigger = script.readCount

        watch.cancel()
        scheduler.advance(by: RegistrySettleWatch.windowLength)

        #expect(scheduler.pendingCount == 0)
        #expect(script.readCount == readsAtTrigger)
    }

    @Test func constantChangeStopsAfterFortyReads() {
        let watch = makeWatch()
        watch.trigger()
        let readsAtTrigger = script.readCount

        for index in 0..<40 {
            script.connections = index.isMultiple(of: 2) ? [Sample.mainConnection, Sample.dellConnection()] : [Sample.mainConnection]
            scheduler.tick()
        }

        #expect(script.readCount - readsAtTrigger == 40)
        #expect(scheduler.pendingCount == 0)
        #expect(counter.value == 40)
    }

    @Test func staleTickAfterRetriggerStartsNoSecondChain() {
        scheduler.runsCancelledWork = true
        let watch = makeWatch()
        watch.trigger()
        scheduler.advance(by: .milliseconds(100))
        watch.trigger()
        let readsAtRetrigger = script.readCount

        scheduler.advance(by: .milliseconds(150))

        #expect(script.readCount == readsAtRetrigger)
        #expect(scheduler.pendingCount == 1)
        scheduler.advance(by: .milliseconds(100))
        #expect(script.readCount - readsAtRetrigger == 1)
        #expect(scheduler.pendingCount == 1)
    }
}
