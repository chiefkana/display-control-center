import Foundation
import Testing

private let repoRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private func compositionSource() throws -> String {
    let url = repoRoot.appendingPathComponent("App/ScreenControl/AppComposition.swift")
    let text = try String(contentsOf: url, encoding: .utf8)
    return text
        .split(separator: "\n", omittingEmptySubsequences: false)
        .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
        .joined(separator: "\n")
}

private func shutdownBody(of source: String) -> String? {
    guard let start = source.range(of: "func shutdown()") else { return nil }
    let rest = source[start.upperBound...]
    guard let end = rest.range(of: "\n    }\n") else { return String(rest) }
    return String(rest[..<end.lowerBound])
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

private func argument(_ label: String, in call: String) -> String? {
    guard let match = call.range(of: label + ":") else { return nil }
    var depth = 0
    var value = ""
    var index = match.upperBound
    while index < call.endIndex {
        let character = call[index]
        let endsArgument = (character == "," || ")]}".contains(character)) && depth == 0
        if endsArgument { break }
        if "([{".contains(character) { depth += 1 }
        if ")]}".contains(character) { depth -= 1 }
        value.append(character)
        index = call.index(after: index)
    }
    return value.trimmingCharacters(in: .whitespacesAndNewlines)
}

@Test func shutdownQuitsTheModelBeforeItRestoresTheDimming() throws {
    let body = try #require(shutdownBody(of: try compositionSource()))

    let quit = try #require(body.range(of: "model.quit()"))
    let restore = try #require(body.range(of: "restoreDimming", options: [.caseInsensitive]))

    #expect(quit.lowerBound < restore.lowerBound)
}

@Test func theCompositionConstructsTheRestoreDimmingUseCase() throws {
    #expect(try compositionSource().contains("RestoreDimming("))
}

@Test func theOldPerDisplayGammaRestoreLoopIsGone() throws {
    let source = try compositionSource()

    #expect(!source.contains("restoreGamma"))
    #expect(!source.contains("displayIDs().forEach"))
}

@Test func theCompositionThrottlesOnlyDDCControllableExternalDisplays() throws {
    let source = try compositionSource()
    let adapterCall = try #require(call("BrightnessPanelAdapter", in: source))
    let predicate = try #require(argument("shouldThrottle", in: adapterCall))

    #expect(predicate.contains("ddc.isControllable"))
    #expect(!predicate.contains("hardware.isControllable"))
    #expect(!predicate.contains("main.isControllable"))
}
