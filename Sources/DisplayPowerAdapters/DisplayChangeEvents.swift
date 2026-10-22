import AppKit
import CoreGraphics
import IOKit

@MainActor
public final class DisplayChangeEvents {
    private let handler: @MainActor () -> Void
    private var context: UnsafeMutableRawPointer?
    private var port: IONotificationPortRef?
    private var iterators: [io_iterator_t] = []
    private var wakeObserver: NSObjectProtocol?

    public init(handler: @escaping @MainActor () -> Void) {
        self.handler = handler
    }

    public func start() {
        guard context == nil else { return }
        let relay = DisplayChangeRelay(handler: handler, settleWatch: makeSettleWatch())
        let context = Unmanaged.passRetained(relay).toOpaque()
        self.context = context
        CGDisplayRegisterReconfigurationCallback(Self.reconfigured, context)
        watchServices(context: context)
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [relay] _ in
            relay.notifyAndSettle()
        }
    }

    public func stop() {
        guard let context else { return }
        Unmanaged<DisplayChangeRelay>.fromOpaque(context).takeUnretainedValue().deactivate()
        CGDisplayRemoveReconfigurationCallback(Self.reconfigured, context)
        iterators.forEach { IOObjectRelease($0) }
        iterators = []
        port.map { IONotificationPortDestroy($0) }
        port = nil
        wakeObserver.map { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        wakeObserver = nil
        Unmanaged<DisplayChangeRelay>.fromOpaque(context).release()
        self.context = nil
    }

    private func makeSettleWatch() -> RegistrySettleWatch {
        RegistrySettleWatch(readConnections: { IORegistryConnectionReader().connections() }, scheduler: MainActorSettleScheduler(), handler: handler)
    }

    private func watchServices(context: UnsafeMutableRawPointer) {
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        self.port = port
        CFRunLoopAddSource(CFRunLoopGetMain(), IONotificationPortGetRunLoopSource(port).takeUnretainedValue(), .commonModes)
        for topic in [kIOFirstMatchNotification, kIOTerminatedNotification] {
            var iterator: io_iterator_t = 0
            let matching = IOServiceMatching("DCPAVServiceProxy")
            guard IOServiceAddMatchingNotification(port, topic, matching, Self.serviceChanged, context, &iterator) == KERN_SUCCESS else { continue }
            iterators.append(iterator)
            Self.drain(iterator)
        }
    }

    private static func drain(_ iterator: io_iterator_t) {
        while case let service = IOIteratorNext(iterator), service != 0 {
            IOObjectRelease(service)
        }
    }

    private static let reconfigured: CGDisplayReconfigurationCallBack = { _, flags, context in
        guard !flags.contains(.beginConfigurationFlag), let context else { return }
        Unmanaged<DisplayChangeRelay>.fromOpaque(context).takeUnretainedValue().notify()
    }

    private static let serviceChanged: IOServiceMatchingCallback = { context, iterator in
        drain(iterator)
        guard let context else { return }
        Unmanaged<DisplayChangeRelay>.fromOpaque(context).takeUnretainedValue().notifyAndSettle()
    }
}
