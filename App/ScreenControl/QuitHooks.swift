import AppKit
import Foundation

@MainActor
final class QuitHooks {
    private static let signals = [SIGTERM, SIGINT, SIGHUP]

    private let onQuit: @MainActor () -> Void
    private var signalSources: [DispatchSourceSignal] = []
    private var powerOffObserver: NSObjectProtocol?

    init(onQuit: @escaping @MainActor () -> Void) {
        self.onQuit = onQuit
    }

    func install() {
        powerOffObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.willPowerOffNotification, object: nil, queue: .main
        ) { [onQuit] _ in
            MainActor.assumeIsolated { onQuit() }
        }
        signalSources = Self.signals.map(makeSource)
    }

    private func makeSource(for signalNumber: Int32) -> DispatchSourceSignal {
        signal(signalNumber, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: signalNumber, queue: .main)
        source.setEventHandler { [onQuit] in
            MainActor.assumeIsolated { onQuit() }
            exit(0)
        }
        source.resume()
        return source
    }
}
