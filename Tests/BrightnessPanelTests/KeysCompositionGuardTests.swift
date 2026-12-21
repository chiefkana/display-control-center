import Foundation
import Testing

private let repoRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private let compositionPath = "App/ScreenControl/AppComposition.swift"
private let keyGlue = "App/ScreenControl/BrightnessKeysGlue.swift"
private let polling = ["Timer", "scheduledTimer", "Task.sleep", "asyncAfter"]

private func code(_ relativePath: String) throws -> String {
    let text = try String(contentsOf: repoRoot.appendingPathComponent(relativePath), encoding: .utf8)
    return text
        .split(separator: "\n", omittingEmptySubsequences: false)
        .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
        .joined(separator: "\n")
}

private func body(of signature: String, in source: String) -> String? {
    guard let start = source.range(of: signature) else { return nil }
    let rest = source[start.upperBound...]
    guard let open = rest.firstIndex(of: "{") else { return nil }
    var depth = 0
    var index = open
    while index < rest.endIndex {
        if rest[index] == "{" { depth += 1 }
        if rest[index] == "}" {
            depth -= 1
            if depth == 0 { return String(rest[rest.index(after: open)..<index]) }
        }
        index = rest.index(after: index)
    }
    return nil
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

@Test func theCompositionConstructsTheBrightnessKeyPipeline() throws {
    let composition = try code(compositionPath)

    for construction in [
        "BrightnessKeyTapController(", "HandleBrightnessKey(", "IndicatorPresenter(",
        "ScreenIndicatorWindowing(", "ListDisplayStates(", "CGEventTapInstaller(",
        "SystemAccessibilityPermission(",
    ] {
        #expect(composition.contains(construction), "missing \(construction)")
    }
}

@Test func theIndicatorPresenterUsesTheTaskBrightnessSchedulerInsideItsConstruction() throws {
    let composition = try code(compositionPath)
    let presenter = try #require(call("IndicatorPresenter", in: composition))

    #expect(presenter.contains("TaskBrightnessScheduler()"))
}

@Test func startObservesAppActivation() throws {
    let start = try #require(body(of: "func start()", in: try code(compositionPath)))

    #expect(start.contains("observeActivation()"))
}

@Test func theActivationObserverRefreshesTheBrightnessKeysOnDidBecomeActive() throws {
    let observer = try #require(body(of: "func observeActivation()", in: try code(compositionPath)))

    #expect(observer.contains("NSApplication.didBecomeActiveNotification"))
    #expect(observer.contains("refreshBrightnessKeys"))
}

@Test func thePanelRefreshesTheBrightnessKeysOnAppearAndShowsTheirMessage() throws {
    let view = try code("App/ScreenControl/DisplayPanelView.swift")

    #expect(view.contains("refreshBrightnessKeys"))
    #expect(view.contains("brightnessKeysMessage"))
}

@Test func theKeyPipelineSharesThePanelBrightnessInstancesAndBuildsNoSecondOne() throws {
    let keys = try #require(body(of: "func makeBrightnessKeys(", in: try code(compositionPath)))

    #expect(keys.contains("HandleBrightnessKey("))
    #expect(keys.contains("brightness.set"))
    #expect(keys.contains("brightness.current"))
    #expect(!keys.contains("SetBrightness("))
    #expect(!keys.contains("CurrentBrightness("))
}

@Test func theKeyGlueFileExistsAndNeverPolls() throws {
    let glue = try code(keyGlue)
    let composition = try code(compositionPath)

    for text in [composition, glue] {
        for pattern in polling {
            #expect(!text.contains(pattern), "\(pattern) found")
        }
    }
}

@Test func theAppIsAnAgentAppWithTheBrightnessKeyProductsLinked() throws {
    let project = try code("project.yml")

    #expect(project.contains("INFOPLIST_KEY_LSUIElement: YES"))
    #expect(project.contains("product: BrightnessKeys\n"))
    #expect(project.contains("product: BrightnessKeysAdapters"))
}
