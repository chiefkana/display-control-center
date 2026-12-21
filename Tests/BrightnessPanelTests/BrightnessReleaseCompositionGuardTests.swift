import Foundation
import Testing

private let repoRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private func compositionSource() throws -> String {
    try String(contentsOf: repoRoot.appendingPathComponent("App/ScreenControl/AppComposition.swift"), encoding: .utf8)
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

private func keyArgument(of call: String) -> String? {
    guard let label = call.range(of: "key:") else { return nil }
    var depth = 0
    var value = ""
    var index = label.upperBound
    while index < call.endIndex {
        let character = call[index]
        let stopsAtClosingBracket = ")]}".contains(character) && depth == 0
        let stopsAtArgumentComma = character == "," && depth == 0
        if stopsAtClosingBracket || stopsAtArgumentComma { break }
        if "([{".contains(character) { depth += 1 }
        if ")]}".contains(character) { depth -= 1 }
        value.append(character)
        index = call.index(after: index)
    }
    return value.trimmingCharacters(in: .whitespacesAndNewlines)
}

@Test func theReleaseRunsInShutdownAfterQuittingTheModelAndRestoringTheDimming() throws {
    let body = try #require(shutdownBody(of: try compositionSource()))

    let quit = try #require(body.range(of: "model.quit()"))
    let restore = try #require(body.range(of: "restoreDimming"))
    let release = try #require(body.range(of: "releaseHardwareBrightness"))

    #expect(quit.lowerBound < restore.lowerBound)
    #expect(restore.lowerBound < release.lowerBound)
}

@Test func theClaimsStoreIsKeyedLikeTheDimmingMemory() throws {
    let source = try compositionSource()

    let memory = try #require(call("UserDefaultsDimmingMemory", in: source))
    let claims = try #require(call("UserDefaultsBrightnessClaims", in: source))

    let memoryKey = try #require(keyArgument(of: memory))
    let claimsKey = try #require(keyArgument(of: claims))

    #expect(memoryKey == claimsKey)
}

@Test func theClaimedDecoratorWrapsTheRoutedHardwareForSetAndCurrentBrightness() throws {
    let source = try compositionSource()

    let claimed = try #require(call("ClaimedHardwareBrightness", in: source))
    let set = try #require(call("SetBrightness", in: source))
    let current = try #require(call("CurrentBrightness", in: source))

    #expect(claimed.contains("hardware: hardware"))
    #expect(claimed.contains("claims: claims"))
    #expect(set.contains("hardware: claimed") || set.contains("hardware: ClaimedHardwareBrightness("))
    #expect(current.contains("hardware: claimed") || current.contains("hardware: ClaimedHardwareBrightness("))
}

@Test func theRuleAndTheReleaseUseTheUndecoratedRoutedHardware() throws {
    let source = try compositionSource()

    let rule = try #require(call("ReapplyClaimedBrightness", in: source))
    let release = try #require(call("ReleaseHardwareBrightness", in: source))

    #expect(rule.contains("hardware: hardware"))
    #expect(release.contains("hardware: hardware"))
    #expect(!rule.contains("claimed"))
    #expect(!release.contains("claimed"))
}
