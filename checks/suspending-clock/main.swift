import Foundation
import SafetyNetAdapters

let startedAt = Date()
let delay = Duration.seconds(10)

func stamp() -> String {
    String(format: "%.1f s since start", Date().timeIntervalSince(startedAt))
}

let scheduler = SuspendingClockWorkScheduler()
_ = scheduler.schedule(after: delay) {
    print("fired at \(stamp())")
    exit(0)
}

print("scheduled at \(stamp()), fires after \(delay) of awake time")
RunLoop.main.run()
