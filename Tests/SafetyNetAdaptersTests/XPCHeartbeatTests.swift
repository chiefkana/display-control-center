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

    init(codeSigningRequirement: String?) {
        let receiver = receiver
        delegate = HeartbeatListener(codeSigningRequirement: codeSigningRequirement) { receiver.pids.append($0) }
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
        let rig = Rig(codeSigningRequirement: nil)
        defer { rig.tearDown() }

        rig.channel.beat()
        let arrived = await waitUntil { !rig.receiver.pids.isEmpty }

        #expect(arrived)
        #expect(rig.receiver.pids == [getpid()])
    }

    @Test func severalBeatsArriveOncePerBeatAndInOrder() async {
        let rig = Rig(codeSigningRequirement: nil)
        defer { rig.tearDown() }

        (0..<5).forEach { _ in rig.channel.beat() }
        let arrived = await waitUntil { rig.receiver.pids.count >= 5 }
        await pause(.milliseconds(200))

        #expect(arrived)
        #expect(rig.receiver.pids == Array(repeating: getpid(), count: 5))
    }

    @Test func beatOnAnInvalidatedConnectionDoesNotCrashOrDeliver() async {
        let rig = Rig(codeSigningRequirement: nil)
        rig.connection.invalidate()
        await pause(.milliseconds(100))

        rig.channel.beat()
        await pause(.milliseconds(300))
        rig.tearDown()

        #expect(rig.receiver.pids.isEmpty)
    }

    @Test func beatAfterTheListenerWentAwayDoesNotCrash() async {
        let rig = Rig(codeSigningRequirement: nil)
        rig.listener.invalidate()
        rig.connection.invalidate()
        await pause(.milliseconds(100))

        rig.channel.beat()
        rig.channel.beat()
        await pause(.milliseconds(300))

        #expect(rig.receiver.pids.isEmpty)
    }

    @Test func invalidatedChannelDeliversNoFurtherBeats() async {
        let rig = Rig(codeSigningRequirement: nil)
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
        let rig = Rig(codeSigningRequirement: nil)
        defer { rig.tearDown() }

        rig.channel.invalidate()
        rig.channel.beat()
        await pause(.milliseconds(300))

        #expect(rig.receiver.pids.isEmpty)
    }

    @Test func invalidatingTwiceIsHarmless() async {
        let rig = Rig(codeSigningRequirement: nil)
        defer { rig.tearDown() }

        rig.channel.invalidate()
        rig.channel.invalidate()
        rig.channel.beat()
        await pause(.milliseconds(200))

        #expect(rig.receiver.pids.isEmpty)
    }

    @Test func beatClaimingAnotherPidThanTheConnectionsIsIgnored() async {
        let rig = Rig(codeSigningRequirement: nil)
        defer { rig.tearDown() }
        let forged = rig.connection.remoteObjectProxyWithErrorHandler { _ in } as? HeartbeatReceiving

        forged?.beat(pid: getpid() + 1)
        rig.channel.beat()
        let arrived = await waitUntil { !rig.receiver.pids.isEmpty }
        await pause(.milliseconds(200))

        #expect(arrived)
        #expect(rig.receiver.pids == [getpid()])
    }

    @Test func beatIsDeliveredWhenTheListenerHasNoCodeSigningRequirement() async {
        let rig = Rig(codeSigningRequirement: nil)
        defer { rig.tearDown() }

        rig.channel.beat()
        let arrived = await waitUntil { !rig.receiver.pids.isEmpty }

        #expect(arrived)
        #expect(rig.receiver.pids == [getpid()])
    }

    @Test func beatFromAPeerNotMeetingTheCodeSigningRequirementIsNeverDelivered() async {
        let rig = Rig(codeSigningRequirement: #"identifier "com.example.nobody""#)
        defer { rig.tearDown() }

        rig.channel.beat()
        rig.channel.beat()
        await pause(.milliseconds(500))

        #expect(rig.receiver.pids.isEmpty)
    }
}

private final class ConnectionCount: @unchecked Sendable {
    private let lock = NSLock()
    private var connections: [NSXPCConnection] = []

    var value: Int { lock.withLock { connections.count } }
    var first: NSXPCConnection? { lock.withLock { connections.first } }
    func add(_ connection: NSXPCConnection) { lock.withLock { connections.append(connection) } }
}

@MainActor
private final class ReconnectRig {
    let receiver = Receiver()
    let built = ConnectionCount()
    let listener = NSXPCListener.anonymous()
    let delegate: HeartbeatListener
    let channel: XPCHeartbeatChannel

    init() {
        let receiver = receiver
        delegate = HeartbeatListener(codeSigningRequirement: nil) { receiver.pids.append($0) }
        listener.delegate = delegate
        listener.resume()
        let endpoint = listener.endpoint
        let built = built
        channel = XPCHeartbeatChannel {
            let connection = NSXPCConnection(listenerEndpoint: endpoint)
            connection.remoteObjectInterface = NSXPCInterface(with: HeartbeatReceiving.self)
            connection.resume()
            built.add(connection)
            return connection
        }
    }

    func tearDown() {
        channel.invalidate()
        listener.invalidate()
    }
}

@MainActor
@Suite struct XPCHeartbeatReconnectTests {
    @Test func beatAfterTheConnectionWasInvalidatedBuildsANewOneAndIsDelivered() async {
        let rig = ReconnectRig()
        defer { rig.tearDown() }
        rig.channel.beat()
        _ = await waitUntil { rig.receiver.pids.count == 1 }
        rig.built.first?.invalidate()
        await pause(.milliseconds(200))

        rig.channel.beat()
        let arrived = await waitUntil { rig.receiver.pids.count == 2 }

        #expect(arrived)
        #expect(rig.receiver.pids == [getpid(), getpid()])
        #expect(rig.built.value == 2)
    }

    @Test func healthyConnectionIsBuiltOnceAndReusedAcrossBeats() async {
        let rig = ReconnectRig()
        defer { rig.tearDown() }

        (0..<4).forEach { _ in rig.channel.beat() }
        let arrived = await waitUntil { rig.receiver.pids.count >= 4 }
        await pause(.milliseconds(200))

        #expect(arrived)
        #expect(rig.built.value == 1)
    }

    @Test func invalidatedChannelStopsDeliveringAndNeverReconnects() async {
        let rig = ReconnectRig()
        defer { rig.tearDown() }
        rig.channel.beat()
        let firstArrived = await waitUntil { rig.receiver.pids.count == 1 }

        rig.channel.invalidate()
        rig.channel.beat()
        rig.channel.beat()
        await pause(.milliseconds(400))

        #expect(firstArrived)
        #expect(rig.receiver.pids.count == 1)
        #expect(rig.built.value == 1)
    }
}
