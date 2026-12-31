import Foundation
import Testing

private let repoRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private let compositionPath = "App/ScreenControl/AppComposition.swift"
private let gluePath = "App/ScreenControl/SpotlightRecoveryGlue.swift"
private let controllerPath = "Sources/DisplayPowerAdapters/SpotlightRecoveryController.swift"
private let adaptersDirectory = "Sources/DisplayPowerAdapters"
private let polling = ["Timer", "scheduledTimer", "Task.sleep", "asyncAfter"]

private func code(_ relativePath: String) throws -> String {
    let text = try String(contentsOf: repoRoot.appendingPathComponent(relativePath), encoding: .utf8)
    return text
        .split(separator: "\n", omittingEmptySubsequences: false)
        .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
        .joined(separator: "\n")
}

private func call(_ name: String, in source: String) -> String? {
    guard let start = source.range(of: name + "(") else { return nil }
    var depth = 0
    var index = start.lowerBound
    while index < source.endIndex {
        let character = source[index]
        if character == "(" { depth += 1 }
        if character == ")" {
            depth -= 1
            if depth == 0 { return String(source[start.lowerBound...index]) }
        }
        index = source.index(after: index)
    }
    return nil
}

private func declaresSpotlightDriverConformance(_ source: String) -> Bool {
    source.split(separator: "\n").contains { line in
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        let isType = trimmed.contains("struct ") || trimmed.contains("class ") || trimmed.contains("actor ")
        guard isType, let colon = trimmed.firstIndex(of: ":") else { return false }
        return trimmed[colon...].contains("SpotlightSystemDriver")
    }
}

private func liveSpotlightDriverSource() throws -> String? {
    let directory = repoRoot.appendingPathComponent(adaptersDirectory)
    let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        .filter { $0.pathExtension == "swift" }
        .sorted { $0.lastPathComponent < $1.lastPathComponent }
    for file in files {
        let text = try code("\(adaptersDirectory)/\(file.lastPathComponent)")
        if declaresSpotlightDriverConformance(text) {
            return text
        }
    }
    return nil
}

@Test func theSpotlightRecoveryGlueExistsAndNeverPolls() throws {
    let glue = try code(gluePath)
    let composition = try code(compositionPath)
    let controller = try code(controllerPath)

    #expect(glue.contains("SpotlightRecovery"))
    #expect(glue.contains("SpotlightRecoveryController"))
    for text in [glue, composition, controller] {
        for pattern in polling {
            #expect(!text.contains(pattern), "\(pattern) found")
        }
    }
}

@Test func theCompositionWiresSpotlightRecoveryIntoDisplayPanelModel() throws {
    let composition = try code(compositionPath)
    let modelCall = try #require(call("DisplayPanelModel", in: composition))

    #expect(composition.contains("SpotlightRecoveryGlue("))
    #expect(composition.contains("SpotlightRecoveryController("))
    #expect(modelCall.contains("spotlightRecovery:"))
}

@Test func theSystemSpotlightDriverCoversBothHostBundlesStickyKeysAndSIGTERM() throws {
    let source = try liveSpotlightDriverSource()
    let driver = try #require(
        source,
        "missing SpotlightSystemDriver implementation in \(adaptersDirectory)")

    for token in [
        "com.apple.campo",
        "com.apple.Spotlight",
        "userHasMovedWindow",
        "lastWindowPosition",
        "lastVisibleScreenRect",
        "SIGTERM",
    ] {
        #expect(driver.contains(token), "missing \(token)")
    }
    for pattern in polling {
        #expect(!driver.contains(pattern), "\(pattern) found")
    }
}
