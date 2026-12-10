import Testing
@testable import SafetyNet

@MainActor
struct HeartbeatTests {
    let channel = FakeChannel()
    let scheduler = FakeScheduler()

    func makeHeartbeat() -> Heartbeat {
        Heartbeat(channel: channel, scheduler: scheduler)
    }

    @Test func intervalIsTwoSeconds() {
        #expect(Heartbeat.interval == .seconds(2))
    }

    @Test func startBeatsImmediately() {
        let heartbeat = makeHeartbeat()
        heartbeat.start()
        #expect(channel.beatCount == 1)
        heartbeat.stop()
    }

    @Test func startSchedulesTheNextBeatTwoSecondsLater() {
        let heartbeat = makeHeartbeat()
        heartbeat.start()
        #expect(scheduler.scheduledDelays == [.seconds(2)])
        heartbeat.stop()
    }

    @Test func eachFiredIntervalBeatsAndSchedulesTheNext() {
        let heartbeat = makeHeartbeat()
        heartbeat.start()
        scheduler.firePending()
        scheduler.firePending()
        #expect(channel.beatCount == 3)
        #expect(scheduler.scheduledDelays == [.seconds(2), .seconds(2), .seconds(2)])
        #expect(scheduler.pending.count == 1)
        heartbeat.stop()
    }

    @Test func stopCancelsThePendingBeat() {
        let heartbeat = makeHeartbeat()
        heartbeat.start()
        #expect(scheduler.pending.count == 1)
        heartbeat.stop()
        #expect(scheduler.pending.isEmpty)
    }

    @Test func noBeatIsSentAfterStop() {
        let heartbeat = makeHeartbeat()
        heartbeat.start()
        #expect(channel.beatCount == 1)
        heartbeat.stop()
        scheduler.scheduled.forEach { $0.fire() }
        #expect(channel.beatCount == 1)
        #expect(scheduler.scheduled.count == 1)
    }

    @Test func startingTwiceDoesNotDoubleUpTheBeats() {
        let heartbeat = makeHeartbeat()
        heartbeat.start()
        heartbeat.start()
        #expect(scheduler.pending.count == 1)
        scheduler.firePending()
        #expect(channel.beatCount == 2)
        #expect(scheduler.pending.count == 1)
    }

    @Test func heartbeatCanStartAgainAfterStop() {
        let heartbeat = makeHeartbeat()
        heartbeat.start()
        heartbeat.stop()
        heartbeat.start()
        #expect(channel.beatCount == 2)
        #expect(scheduler.pending.count == 1)
    }

    @Test func droppedHeartbeatDeallocatesAndStopsBeating() {
        var heartbeat: Heartbeat? = makeHeartbeat()
        weak let released = heartbeat
        heartbeat?.start()
        heartbeat = nil
        #expect(released == nil)
        scheduler.firePending()
        #expect(channel.beatCount == 1)
    }
}
