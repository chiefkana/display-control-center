import Foundation
@testable import SafetyNetAdapters
import Testing

@MainActor
private final class Receiver {
    var pids: [pid_t] = []
}

@MainActor
private final class Rig {
    let receiver = Receiver()
    let delegate: HeartbeatListener
    let listener = NSXPCListener.anonymous()
    let connection: NSXPCConnection
    let channel: XPCHeartbeatChannel

    init() {
        let receiver = receiver
        delegate = HeartbeatListener { receiver.pids.append($0) }
        listener.delegate = delegate
        listener.resume()
        connection = NSXPCConnection(listenerEndpoint: listener.endpoint)
        connection.remoteObjectInterface = NSXPCInterface(with: HeartbeatReceiving.self)
        connection.resume()
        channel = XPCHeartbeatChannel(connection: connection)
    }

    func tearDown() {
        connection.invalidate()
        listener.invalidate()
    }
}

@MainActor
@Suite struct XPCHeartbeatTests {
    @Test func beatArrivesWithTheSendersPid() async {
        let rig = Rig()
        defer { rig.tearDown() }

        rig.channel.beat()
        let arrived = await waitUntil { !rig.receiver.pids.isEmpty }

        #expect(arrived)
        #expect(rig.receiver.pids == [getpid()])
    }

    @Test func severalBeatsArriveOncePerBeatAndInOrder() async {
        let rig = Rig()
        defer { rig.tearDown() }

        (0..<5).forEach { _ in rig.channel.beat() }
        let arrived = await waitUntil { rig.receiver.pids.count >= 5 }
        await pause(.milliseconds(200))

        #expect(arrived)
        #expect(rig.receiver.pids == Array(repeating: getpid(), count: 5))
    }

    @Test func beatOnAnInvalidatedConnectionDoesNotCrashOrDeliver() async {
        let rig = Rig()
        rig.connection.invalidate()
        await pause(.milliseconds(100))

        rig.channel.beat()
        await pause(.milliseconds(300))
        rig.tearDown()

        #expect(rig.receiver.pids.isEmpty)
    }

    @Test func beatAfterTheListenerWentAwayDoesNotCrash() async {
        let rig = Rig()
        rig.listener.invalidate()
        rig.connection.invalidate()
        await pause(.milliseconds(100))

        rig.channel.beat()
        rig.channel.beat()
        await pause(.milliseconds(300))

        #expect(rig.receiver.pids.isEmpty)
    }

    @Test func invalidatedChannelDeliversNoFurtherBeats() async {
        let rig = Rig()
        defer { rig.tearDown() }
        rig.channel.beat()
        let firstArrived = await waitUntil { rig.receiver.pids.count == 1 }

        rig.channel.invalidate()
        rig.channel.beat()
        await pause(.milliseconds(300))

        #expect(firstArrived)
        #expect(rig.receiver.pids.count == 1)
    }

    @Test func channelInvalidatedBeforeAnyBeatDeliversNothing() async {
        let rig = Rig()
        defer { rig.tearDown() }

        rig.channel.invalidate()
        rig.channel.beat()
        await pause(.milliseconds(300))

        #expect(rig.receiver.pids.isEmpty)
    }

    @Test func invalidatingTwiceIsHarmless() async {
        let rig = Rig()
        defer { rig.tearDown() }

        rig.channel.invalidate()
        rig.channel.invalidate()
        rig.channel.beat()
        await pause(.milliseconds(200))

        #expect(rig.receiver.pids.isEmpty)
    }

    @Test func beatClaimingAnotherPidThanTheConnectionsIsIgnored() async {
        let rig = Rig()
        defer { rig.tearDown() }
        let forged = rig.connection.remoteObjectProxyWithErrorHandler { _ in } as? HeartbeatReceiving

        forged?.beat(pid: getpid() + 1)
        rig.channel.beat()
        let arrived = await waitUntil { !rig.receiver.pids.isEmpty }
        await pause(.milliseconds(200))

        #expect(arrived)
        #expect(rig.receiver.pids == [getpid()])
    }
}
