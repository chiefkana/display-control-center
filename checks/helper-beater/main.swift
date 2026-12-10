import Foundation
import SafetyNetAdapters

let channel = XPCHeartbeatChannel(machServiceName: WatchdogService.machServiceName)
print("HelperBeater pid \(getpid())")

let timer = Timer(timeInterval: 2, repeats: true) { _ in
    MainActor.assumeIsolated { channel.beat() }
}
RunLoop.main.add(timer, forMode: .common)
channel.beat()
RunLoop.main.run()
