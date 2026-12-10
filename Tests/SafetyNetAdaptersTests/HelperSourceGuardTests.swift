import Foundation
@testable import SafetyNetAdapters
import Testing

private let repoRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private let launchSamples: [(symbol: String, line: String)] = [
    (#"openApplication"#, "NSWorkspace.shared.openApplication(at: url, configuration: c)"),
    (#"NSWorkspace\.shared\.launch"#, "NSWorkspace.shared.launchApplication(\"X\")"),
    (#"\bProcess\("#, "let task = Process()"),
    (#"posix_spawn"#, "posix_spawn(&pid, path, nil, nil, argv, environ)"),
    (#"\bexecv"#, "execv(path, argv)"),
    (#"SMAppService\.mainApp"#, "try SMAppService.mainApp.register()"),
    (#"NSTask"#, "let task = NSTask()"),
    (#"LSOpen"#, "LSOpenCFURLRef(url, nil)"),
    (#"NSWorkspace\.shared\.open"#, "NSWorkspace.shared.open(url)"),
    (#"\bsystem\("#, "system(\"open -a Screen\")"),
    (#"launchApplication"#, "workspace.launchApplication(\"Screen Control\")"),
    (#"SMAppService\.loginItem"#, "SMAppService.loginItem(identifier: id).register()"),
]

private let launchSymbols = launchSamples.map(\.symbol)

private func swiftFiles(under relativePath: String) -> [URL] {
    let directory = repoRoot.appendingPathComponent(relativePath)
    let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil)
    return (enumerator?.allObjects as? [URL] ?? []).filter { $0.pathExtension == "swift" }
}

private func launchSymbolHits(in files: [URL]) -> [String] {
    files.flatMap { file -> [String] in
        let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
        return launchSymbols
            .filter { text.range(of: $0, options: .regularExpression) != nil }
            .map { "\(file.lastPathComponent): \($0)" }
    }
}

private func text(at relativePath: String) -> String {
    (try? String(contentsOf: repoRoot.appendingPathComponent(relativePath), encoding: .utf8)) ?? ""
}

@Suite struct HelperSourceGuardTests {
    @Test func watchdogHelperSourceExists() {
        #expect(!swiftFiles(under: "Sources/SafetyNetAdapters").filter { $0.lastPathComponent == "WatchdogHelper.swift" }.isEmpty)
    }

    @Test func safetyNetAdaptersSourcesUseNoLaunchApi() {
        let files = swiftFiles(under: "Sources/SafetyNetAdapters")

        #expect(!files.isEmpty)
        #expect(launchSymbolHits(in: files).isEmpty)
    }

    @Test func safetyNetPolicySourcesUseNoLaunchApi() {
        let files = swiftFiles(under: "Sources/SafetyNet")

        #expect(!files.isEmpty)
        #expect(launchSymbolHits(in: files).isEmpty)
    }

    @Test func helperExecutableSourcesExistAndUseNoLaunchApi() {
        let files = swiftFiles(under: "Helper/ScreenControlWatchdog")

        #expect(files.contains { $0.lastPathComponent == "main.swift" })
        #expect(launchSymbolHits(in: files).isEmpty)
    }

    @Test(arguments: launchSamples.map(\.line))
    func launchSymbolScanFlagsAForbiddenCall(line: String) {
        let probe = FileManager.default.temporaryDirectory.appendingPathComponent("launch-probe-\(UUID().uuidString).swift")
        try? line.write(to: probe, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: probe) }

        #expect(!launchSymbolHits(in: [probe]).isEmpty)
    }

    @Test func launchAgentPlistKeepsTheHelperAliveWithoutLaunchingTheApp() throws {
        let data = try Data(contentsOf: repoRoot.appendingPathComponent("Helper/com.kaspi.ScreenControl.watchdog.plist"))
        let plist = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        let allowedKeys: Set<String> = ["Label", "BundleProgram", "MachServices", "KeepAlive", "RunAtLoad", "ProcessType", "AssociatedBundleIdentifiers"]
        let machServices = plist["MachServices"] as? [String: Any]

        #expect(plist["Label"] as? String == WatchdogService.machServiceName)
        #expect(plist["BundleProgram"] as? String == "Contents/MacOS/ScreenControlWatchdog")
        #expect(machServices?[WatchdogService.machServiceName] != nil)
        #expect(plist["KeepAlive"] as? Bool == true)
        #expect(plist["RunAtLoad"] as? Bool == true)
        #expect(Set(plist.keys).isSubset(of: allowedKeys))
    }

    @Test func projectEmbedsTheHelperAndItsPlistInTheAppBundle() {
        let project = text(at: "project.yml")

        #expect(project.contains("ScreenControlWatchdog:"))
        #expect(project.contains("type: tool"))
        #expect(project.contains("Helper/ScreenControlWatchdog"))
        #expect(project.contains("subpath: Contents/Library/LaunchAgents"))
        #expect(project.contains("com.kaspi.ScreenControl.watchdog.plist"))
    }

    @Test(arguments: ["Helper/ScreenControlWatchdog/main.swift", "checks/helper-beater/main.swift"])
    func machServiceNameComesFromTheSharedConstant(path: String) {
        let source = text(at: path)

        #expect(source.contains("WatchdogService.machServiceName"))
        #expect(!source.contains(WatchdogService.machServiceName))
    }

    @Test func plistLabelAndMachServiceNameMatchTheSharedConstant() throws {
        let data = try Data(contentsOf: repoRoot.appendingPathComponent("Helper/com.kaspi.ScreenControl.watchdog.plist"))
        let plist = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        let machServices = try #require(plist["MachServices"] as? [String: Any])

        #expect(Set(machServices.keys) == [WatchdogService.machServiceName])
        #expect(plist["Label"] as? String == WatchdogService.machServiceName)
    }
}
