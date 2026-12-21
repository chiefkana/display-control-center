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

private func methods(in source: String) -> [(name: String, body: String)] {
    var result: [(name: String, body: String)] = []
    var searchStart = source.startIndex
    while let range = source.range(of: "func ", range: searchStart..<source.endIndex) {
        let rest = source[range.upperBound...]
        guard let paren = rest.firstIndex(of: "(") else { break }
        let name = String(rest[..<paren]).trimmingCharacters(in: .whitespaces)
        if let methodBody = body(of: "func \(name)(", in: String(source[range.lowerBound...])) {
            result.append((name: name, body: methodBody))
        }
        searchStart = paren
    }
    return result
}

private func reachable(
    from entryName: String,
    in all: [(name: String, body: String)]
) -> [(name: String, body: String)] {
    var result: [(name: String, body: String)] = []
    var visited: Set<String> = []
    var queue = all.filter { $0.name == entryName }
    while !queue.isEmpty {
        let current = queue.removeFirst()
        guard visited.insert(current.name).inserted else { continue }
        result.append(current)
        let callees = all.filter { !visited.contains($0.name) && current.body.contains("\($0.name)(") }
        queue.append(contentsOf: callees)
    }
    return result
}

private func balancedEnd(
    from open: String.Index,
    openChar: Character,
    closeChar: Character,
    in source: String
) -> String.Index? {
    guard open < source.endIndex, source[open] == openChar else { return nil }
    var depth = 0
    var index = open
    while index < source.endIndex {
        let character = source[index]
        if character == openChar { depth += 1 }
        if character == closeChar { depth -= 1 }
        if depth == 0 { return source.index(after: index) }
        index = source.index(after: index)
    }
    return nil
}

private func observerRegistrations(in source: String) -> [String] {
    var result: [String] = []
    var searchStart = source.startIndex
    while let range = source.range(of: "addObserver(", range: searchStart..<source.endIndex) {
        let openParen = source.index(before: range.upperBound)
        guard let afterParen = balancedEnd(from: openParen, openChar: "(", closeChar: ")", in: source) else { break }
        let lineStart = source[..<range.lowerBound].lastIndex(of: "\n").map { source.index(after: $0) } ?? source.startIndex
        var end = afterParen
        let trailing = source[afterParen...].drop(while: { $0.isWhitespace })
        if trailing.first == "{",
           let afterBrace = balancedEnd(from: trailing.startIndex, openChar: "{", closeChar: "}", in: source) {
            end = afterBrace
        }
        result.append(String(source[lineStart..<end]))
        searchStart = end
    }
    return result
}

private func invokesRefreshBrightnessKeys(
    _ snippet: String,
    methods all: [(name: String, body: String)]
) -> Bool {
    if snippet.contains("refreshBrightnessKeys") { return true }
    let callees = all.filter { snippet.contains("\($0.name)(") }
    let bodies = callees.flatMap { reachable(from: $0.name, in: all) }.map(\.body)
    return bodies.contains { $0.contains("refreshBrightnessKeys") }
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

@Test func startRefreshesBrightnessKeysWhenAWindowBecomesKey() throws {
    let composition = try code(compositionPath)
    let all = methods(in: composition)
    let registrations = reachable(from: "start", in: all).flatMap { observerRegistrations(in: $0.body) }
    let registration = try #require(
        registrations.first { $0.contains("NSWindow.didBecomeKeyNotification") },
        "start() must wire an addObserver registration for NSWindow.didBecomeKeyNotification")

    #expect(invokesRefreshBrightnessKeys(registration, methods: all))
}

@Test func startRefreshesBrightnessKeysWhenAccessibilityChanges() throws {
    let composition = try code(compositionPath)
    let all = methods(in: composition)
    let registrations = reachable(from: "start", in: all).flatMap { observerRegistrations(in: $0.body) }
    let registration = try #require(
        registrations.first {
            $0.contains("DistributedNotificationCenter.default()") && $0.contains("com.apple.accessibility.api")
        },
        "start() must wire a DistributedNotificationCenter addObserver registration for com.apple.accessibility.api")

    #expect(invokesRefreshBrightnessKeys(registration, methods: all))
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
