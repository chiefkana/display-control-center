import Foundation
import Testing

private let repoRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private func compositionSource() throws -> String {
    let url = repoRoot.appendingPathComponent("App/ScreenControl/AppComposition.swift")
    return try String(contentsOf: url, encoding: .utf8)
}

private func shutdownBody(of source: String) -> String? {
    guard let start = source.range(of: "func shutdown()") else { return nil }
    let rest = source[start.upperBound...]
    guard let end = rest.range(of: "\n    }\n") else { return String(rest) }
    return String(rest[..<end.lowerBound])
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
