import Foundation
import Testing

private let repoRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private struct AppIconContents: Decodable {
    struct Image: Decodable {
        let filename: String?
        let idiom: String
        let scale: String
        let size: String
    }

    let images: [Image]
}

private func readFile(_ relativePath: String) throws -> String {
    try String(contentsOf: repoRoot.appendingPathComponent(relativePath), encoding: .utf8)
}

private func stripLineComments(_ text: String) -> String {
    text
        .split(separator: "\n", omittingEmptySubsequences: false)
        .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
        .joined(separator: "\n")
}

private func yamlBlock(named key: String, indent: Int, in text: String) -> String? {
    let header = String(repeating: " ", count: indent) + key + ":"
    let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
    guard let start = lines.firstIndex(where: { $0 == header }) else { return nil }
    var body: [String] = []
    for line in lines[(start + 1)...] {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty, !trimmed.hasPrefix("#") {
            let leadingSpaces = line.prefix(while: { $0 == " " }).count
            if leadingSpaces <= indent { break }
        }
        body.append(line)
    }
    return body.joined(separator: "\n")
}

private func yamlSetting(_ key: String, in settingsBlock: String) -> String? {
    for line in settingsBlock.split(separator: "\n") {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.hasPrefix("#"), trimmed.hasPrefix(key + ":") else { continue }
        let raw = trimmed.dropFirst(key.count + 1).trimmingCharacters(in: .whitespaces)
        return raw.trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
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

@Test func projectSetsDisplayNameAndAppIcon() throws {
    let project = try readFile("project.yml")
    let targets = try #require(yamlBlock(named: "targets", indent: 0, in: project))
    let target = try #require(yamlBlock(named: "ScreenControl", indent: 2, in: targets))
    let settings = try #require(yamlBlock(named: "settings", indent: 4, in: target))

    #expect(yamlSetting("INFOPLIST_KEY_CFBundleDisplayName", in: settings) == "Screen Control")
    #expect(yamlSetting("ASSETCATALOG_COMPILER_APPICON_NAME", in: settings) == "AppIcon")
}

@Test func appIconAssetCatalogExistsAndContainsAllReferencedFiles() throws {
    let assetsDir = repoRoot.appendingPathComponent("App/ScreenControl/Assets.xcassets")
    let rootContentsURL = assetsDir.appendingPathComponent("Contents.json")
    let appIconDir = assetsDir.appendingPathComponent("AppIcon.appiconset")
    let iconContentsURL = appIconDir.appendingPathComponent("Contents.json")

    try #require(
        FileManager.default.fileExists(atPath: rootContentsURL.path),
        "missing App/ScreenControl/Assets.xcassets/Contents.json")
    try #require(
        FileManager.default.fileExists(atPath: iconContentsURL.path),
        "missing App/ScreenControl/Assets.xcassets/AppIcon.appiconset/Contents.json")

    _ = try JSONSerialization.jsonObject(with: Data(contentsOf: rootContentsURL))
    let contents = try JSONDecoder().decode(AppIconContents.self, from: Data(contentsOf: iconContentsURL))

    let expectedSlots = [
        ("16x16", "1x"), ("16x16", "2x"),
        ("32x32", "1x"), ("32x32", "2x"),
        ("128x128", "1x"), ("128x128", "2x"),
        ("256x256", "1x"), ("256x256", "2x"),
        ("512x512", "1x"), ("512x512", "2x"),
    ]

    for (size, scale) in expectedSlots {
        let entry = try #require(
            contents.images.first { $0.idiom == "mac" && $0.size == size && $0.scale == scale },
            "missing macOS AppIcon slot \(size) @\(scale)")
        let filename = try #require(entry.filename, "missing filename for \(size) @\(scale)")
        #expect(filename.hasSuffix(".png"), "expected PNG for \(size) @\(scale), got \(filename)")
    }

    for image in contents.images {
        let filename = try #require(image.filename, "missing filename for \(image.size) @\(image.scale)")
        let fileURL = appIconDir.appendingPathComponent(filename)
        try #require(FileManager.default.fileExists(atPath: fileURL.path), "missing icon file \(filename)")
        let data = try Data(contentsOf: fileURL)
        #expect(!data.isEmpty, "icon file \(filename) is empty")
    }
}

@Test func menuBarKeepsTheDisplaySymbol() throws {
    let source = stripLineComments(try readFile("App/ScreenControl/ScreenControlApp.swift"))
    let menuBar = try #require(call("MenuBarExtra", in: source))

    #expect(menuBar.contains(#"systemImage: "display.2""#))
}

@Test func gitignoreIgnoresDSStore() throws {
    let lines = try readFile(".gitignore")
        .split(separator: "\n", omittingEmptySubsequences: false)
        .map { $0.trimmingCharacters(in: .whitespaces) }

    #expect(lines.contains(".DS_Store"))
}
