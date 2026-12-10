import Foundation
@testable import SafetyNetAdapters
import Testing

@MainActor
@Suite struct BundleAppProcessTests {
    final class Lookup {
        var pids: [pid_t]
        private(set) var askedFor: [String] = []

        init(_ pids: [pid_t]) { self.pids = pids }

        func find(_ bundleIdentifier: String) -> [pid_t] {
            askedFor.append(bundleIdentifier)
            return pids
        }
    }

    private func process(_ lookup: Lookup) -> BundleAppProcess {
        BundleAppProcess(bundleIdentifier: "com.example.screen-control") { lookup.find($0) }
    }

    @Test func isNotRunningWhenNoProcessMatchesTheBundleIdentifier() {
        let process = process(Lookup([]))

        #expect(!process.isRunning)
        #expect(process.runningPID == nil)
    }

    @Test(arguments: [([4242], 4242), ([300, 100, 200], 300)] as [([pid_t], pid_t)])
    func isRunningAndExposesTheFirstMatchingPid(pids: [pid_t], expected: pid_t) {
        let process = process(Lookup(pids))

        #expect(process.isRunning)
        #expect(process.runningPID == expected)
    }

    @Test func asksTheLookupForItsOwnBundleIdentifier() {
        let lookup = Lookup([1])
        let process = process(lookup)

        _ = process.isRunning
        _ = process.runningPID

        #expect(!lookup.askedFor.isEmpty)
        #expect(Set(lookup.askedFor) == ["com.example.screen-control"])
    }

    @Test func followsTheAppQuittingAndRelaunching() {
        let lookup = Lookup([10])
        let process = process(lookup)
        let whileRunning = process.isRunning

        lookup.pids = []
        let afterQuit = process.isRunning
        lookup.pids = [20]

        #expect(whileRunning)
        #expect(!afterQuit)
        #expect(process.isRunning)
        #expect(process.runningPID == 20)
    }

    @Test func defaultLookupFindsTheRunningFinder() {
        let process = BundleAppProcess(bundleIdentifier: "com.apple.finder")

        #expect(process.isRunning)
        #expect(process.runningPID != nil)
    }

    @Test func defaultLookupFindsNothingForABogusBundleIdentifier() {
        let process = BundleAppProcess(bundleIdentifier: "invalid.screen-control.tests.nonexistent")

        #expect(!process.isRunning)
        #expect(process.runningPID == nil)
    }
}
