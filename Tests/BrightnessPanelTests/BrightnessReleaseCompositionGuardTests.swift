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

private func balancedSlice(
    from open: String.Index,
    openChar: Character,
    closeChar: Character,
    in source: String
) -> (slice: String, end: String.Index)? {
    guard open < source.endIndex, source[open] == openChar else { return nil }
    var depth = 0
    var index = open
    while index < source.endIndex {
        let character = source[index]
        if character == openChar { depth += 1 }
        if character == closeChar {
            depth -= 1
            if depth == 0 {
                let end = source.index(after: index)
                return (String(source[open..<end]), end)
            }
        }
        index = source.index(after: index)
    }
    return nil
}

private func shutdownBody(of source: String) -> String? {
    guard let start = source.range(of: "func shutdown()") else { return nil }
    let rest = source[start.upperBound...]
    guard let end = rest.range(of: "\n    }\n") else { return String(rest) }
    return String(rest[..<end.lowerBound])
}

private func call(_ name: String, in source: String) -> String? {
    guard let start = source.range(of: name + "(") else { return nil }
    let openParen = source.index(before: start.upperBound)
    guard let paren = balancedSlice(from: openParen, openChar: "(", closeChar: ")", in: source) else {
        return nil
    }
    return String(source[start.lowerBound..<paren.end])
}

private func argument(_ label: String, in call: String) -> String? {
    guard let match = call.range(of: label + ":") else { return nil }
    var depth = 0
    var value = ""
    var index = match.upperBound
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

private func displaysResolver(in source: String) -> String? {
    guard let start = source.range(of: "UserDefaultsBrightnessClaims(") else { return nil }
    let openParen = source.index(before: start.upperBound)
    guard let paren = balancedSlice(from: openParen, openChar: "(", closeChar: ")", in: source) else {
        return nil
    }
    if let labeled = argument("displays", in: paren.slice) {
        return labeled
    }
    let trailing = source[paren.end...].drop(while: { $0.isWhitespace })
    guard trailing.first == "{" else { return nil }
    return balancedSlice(from: trailing.startIndex, openChar: "{", closeChar: "}", in: source)?.slice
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

    let memoryKey = try #require(argument("key", in: memory))
    let claimsKey = try #require(argument("key", in: claims))

    #expect(memoryKey == claimsKey)
}

@Test func theClaimsStoreResolvesConnectedDisplaysFromTheDisplayList() throws {
    let source = try compositionSource()
    let resolver = try #require(displaysResolver(in: source))

    #expect(resolver.contains("list.entries()"))
    #expect(resolver.contains(".map"))
    #expect(resolver.contains(".display.id"))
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
