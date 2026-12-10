import AppKit

private let systemDefinedEventType: UInt32 = 14
private let auxControlButtonsSubtype: Int16 = 8

private final class TapContext {
    let handler: TapHandler
    var port: CFMachPort?

    init(handler: @escaping TapHandler) {
        self.handler = handler
    }
}

private func tapCallback(
    _ proxy: CGEventTapProxy,
    _ type: CGEventType,
    _ event: CGEvent,
    _ refcon: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let refcon else { return Unmanaged.passUnretained(event) }
    let context = Unmanaged<TapContext>.fromOpaque(refcon).takeUnretainedValue()

    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let port = context.port { CGEvent.tapEnable(tap: port, enable: true) }
        return Unmanaged.passUnretained(event)
    }

    guard
        type.rawValue == systemDefinedEventType,
        let nsEvent = NSEvent(cgEvent: event),
        nsEvent.subtype.rawValue == auxControlButtonsSubtype
    else {
        return Unmanaged.passUnretained(event)
    }

    let modifiers = ModifierFlags(
        option: event.flags.contains(.maskAlternate),
        shift: event.flags.contains(.maskShift)
    )
    let handler = context.handler
    let key = MediaKeyEvent.decode(data1: nsEvent.data1)
    let disposition = MainActor.assumeIsolated { handler(key, modifiers) }
    return disposition == .consume ? nil : Unmanaged.passUnretained(event)
}

@MainActor
public final class CGEventTapInstaller: TapInstaller {
    private var port: CFMachPort?
    private var source: CFRunLoopSource?
    private var context: Unmanaged<TapContext>?

    public init() {}

    public func install(handler: @escaping TapHandler) -> Bool {
        let retained = Unmanaged.passRetained(TapContext(handler: handler))
        let mask = CGEventMask(1) << systemDefinedEventType
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: tapCallback,
            userInfo: retained.toOpaque()
        ) else {
            retained.release()
            return false
        }
        let source = CFMachPortCreateRunLoopSource(nil, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        retained.takeUnretainedValue().port = port

        self.port = port
        self.source = source
        self.context = retained
        return true
    }

    public func remove() {
        guard let port, let source, let context else { return }
        CGEvent.tapEnable(tap: port, enable: false)
        CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        CFMachPortInvalidate(port)
        context.release()

        self.port = nil
        self.source = nil
        self.context = nil
    }
}
