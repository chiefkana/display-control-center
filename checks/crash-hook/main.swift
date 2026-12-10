import DisplayPowerAdapters
import Foundation
import SafetyNetAdapters

let enabler = CrashSafeDisplayEnabler()
enabler.prepare()
CrashHook(installer: SigactionSignalInstaller(), restore: enabler.enableAll).install()

print("CrashHookCheck pid \(getpid())")
RunLoop.main.run()
