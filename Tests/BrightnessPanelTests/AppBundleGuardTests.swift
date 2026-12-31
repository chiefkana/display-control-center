import CoreGraphics
import Foundation
import ImageIO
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

private struct PixelBounds {
    let minX: Int
    let maxX: Int
    let minY: Int
    let maxY: Int
}

private struct RGBAPixel {
    let red: UInt8
    let green: UInt8
    let blue: UInt8
    let alpha: UInt8
}

private struct RGBAImage {
    let width: Int
    let height: Int
    let pixels: [UInt8]

    func pixel(atX x: Int, y: Int) -> RGBAPixel {
        let offset = (y * width + x) * 4
        return RGBAPixel(
            red: pixels[offset],
            green: pixels[offset + 1],
            blue: pixels[offset + 2],
            alpha: pixels[offset + 3])
    }

    func alpha(atX x: Int, y: Int) -> UInt8 {
        pixel(atX: x, y: y).alpha
    }

    var opaqueFraction: Double {
        let total = width * height
        guard total > 0 else { return 0 }
        var opaque = 0
        for index in stride(from: 3, to: pixels.count, by: 4) where pixels[index] > 0 {
            opaque += 1
        }
        return Double(opaque) / Double(total)
    }

    var opaqueBounds: PixelBounds? {
        var minX = width
        var maxX = -1
        var minY = height
        var maxY = -1
        for pixelIndex in 0..<(width * height) where pixels[pixelIndex * 4 + 3] > 0 {
            let x = pixelIndex % width
            let y = pixelIndex / width
            minX = min(minX, x)
            maxX = max(maxX, x)
            minY = min(minY, y)
            maxY = max(maxY, y)
        }
        guard maxX >= 0 else { return nil }
        return PixelBounds(minX: minX, maxX: maxX, minY: minY, maxY: maxY)
    }
}

private func loadRGBAImage(at url: URL) throws -> RGBAImage {
    let source = try #require(
        CGImageSourceCreateWithURL(url as CFURL, nil),
        "could not open image source at \(url.path)")
    let image = try #require(
        CGImageSourceCreateImageAtIndex(source, 0, nil),
        "could not decode CGImage at \(url.path)")
    let width = image.width
    let height = image.height
    var pixels = [UInt8](repeating: 0, count: width * height * 4)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
    let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
        guard let base = buffer.baseAddress,
              let context = CGContext(
                  data: base,
                  width: width,
                  height: height,
                  bitsPerComponent: 8,
                  bytesPerRow: width * 4,
                  space: colorSpace,
                  bitmapInfo: bitmapInfo)
        else { return false }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return true
    }
    try #require(drawn, "could not render RGBA8 bitmap for \(url.path)")
    return RGBAImage(width: width, height: height, pixels: pixels)
}

@Test func projectSetsDisplayNameAndAppIcon() throws {
    let project = try readFile("project.yml")
    let targets = try #require(yamlBlock(named: "targets", indent: 0, in: project))
    let target = try #require(yamlBlock(named: "ScreenControl", indent: 2, in: targets))
    let settings = try #require(yamlBlock(named: "settings", indent: 4, in: target))

    #expect(yamlSetting("INFOPLIST_KEY_CFBundleDisplayName", in: settings) == "Display Control Center")
    #expect(yamlSetting("ASSETCATALOG_COMPILER_APPICON_NAME", in: settings) == "AppIcon")
}

@Test func projectNamesAppBundleDisplayControlCenter() throws {
    let project = try readFile("project.yml")
    let targets = try #require(yamlBlock(named: "targets", indent: 0, in: project))
    let appTarget = try #require(yamlBlock(named: "ScreenControl", indent: 2, in: targets))
    let appSettings = try #require(yamlBlock(named: "settings", indent: 4, in: appTarget))
    let appBase = try #require(yamlBlock(named: "base", indent: 6, in: appSettings))

    #expect(yamlSetting("PRODUCT_NAME", in: appBase) == "Display Control Center")
    #expect(yamlSetting("PRODUCT_BUNDLE_IDENTIFIER", in: appBase) == "com.kaspi.ScreenControl")

    let helperTarget = try #require(yamlBlock(named: "ScreenControlWatchdog", indent: 2, in: targets))
    let helperSettings = try #require(yamlBlock(named: "settings", indent: 4, in: helperTarget))
    let helperBase = try #require(yamlBlock(named: "base", indent: 6, in: helperSettings))

    #expect(yamlSetting("PRODUCT_NAME", in: helperBase) == "ScreenControlWatchdog")
}

@Test func appUserFacingTitlesAndMessagesUseDisplayControlCenter() throws {
    let appSource = stripLineComments(try readFile("App/ScreenControl/ScreenControlApp.swift"))
    let menuBar = try #require(call("MenuBarExtra", in: appSource))
    #expect(menuBar == #"MenuBarExtra("Display Control Center", systemImage: "display.2")"#)

    let mainWindow = stripLineComments(try readFile("App/ScreenControl/MainWindow.swift"))
    #expect(mainWindow.contains(#"window.title = "Display Control Center""#))
    #expect(!mainWindow.contains("Screen Control"))

    let launchAtLogin = stripLineComments(try readFile("App/ScreenControl/SMAppServiceLaunchAtLogin.swift"))
    #expect(launchAtLogin.contains("Display Control Center"))
    #expect(!launchAtLogin.contains("Screen Control"))

    let watchdogRegistration = stripLineComments(
        try readFile("App/ScreenControl/SMAppServiceWatchdogRegistration.swift"))
    #expect(watchdogRegistration.contains("Display Control Center"))
    #expect(!watchdogRegistration.contains("Screen Control"))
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

private let appIcon1024Path = "App/ScreenControl/Assets.xcassets/AppIcon.appiconset/icon-1024.png"

@Test func appIconFillsTheMacOSSquircleGrid() throws {
    let iconURL = repoRoot.appendingPathComponent(appIcon1024Path)
    let image = try loadRGBAImage(at: iconURL)

    try #require(image.width == 1024)
    try #require(image.height == 1024)

    let transparentPoints = [
        (10, 10), (1014, 10), (10, 1014), (1014, 1014), (512, 50),
        (110, 110), (914, 110), (110, 914), (914, 914),
    ]
    for (x, y) in transparentPoints {
        #expect(image.alpha(atX: x, y: y) == 0, "expected transparent pixel at (\(x), \(y))")
    }

    let opaqueMidEdges = [(512, 108), (512, 916), (108, 512), (916, 512)]
    for (x, y) in opaqueMidEdges {
        #expect(image.alpha(atX: x, y: y) == 255, "expected opaque squircle edge at (\(x), \(y))")
    }

    let coverage = image.opaqueFraction
    #expect(
        coverage >= 0.58 && coverage <= 0.66,
        "expected squircle coverage in 0.58...0.66, got \(coverage)")

    let bounds = try #require(image.opaqueBounds, "expected non-transparent pixels in icon-1024.png")
    #expect((98...102).contains(bounds.minX), "expected minX in 98...102, got \(bounds.minX)")
    #expect((921...925).contains(bounds.maxX), "expected maxX in 921...925, got \(bounds.maxX)")
    #expect((98...102).contains(bounds.minY), "expected minY in 98...102, got \(bounds.minY)")
    #expect((921...925).contains(bounds.maxY), "expected maxY in 921...925, got \(bounds.maxY)")
}

@Test func appIconOuterSquircleIsWarmBeigeCasingWithNoDarkBorder() throws {
    let iconURL = repoRoot.appendingPathComponent(appIcon1024Path)
    let image = try loadRGBAImage(at: iconURL)

    try #require(image.width == 1024)
    try #require(image.height == 1024)

    let outerCasingEdges: [(label: String, x: Int, y: Int)] = [
        ("top edge", 512, 118),
        ("bottom edge", 512, 906),
        ("left edge", 118, 512),
        ("right edge", 906, 512),
    ]
    for (label, x, y) in outerCasingEdges {
        let pixel = image.pixel(atX: x, y: y)
        #expect(
            pixel.red >= 190 && pixel.green >= 175 && pixel.blue >= 145 && pixel.alpha == 255,
            "expected warm beige casing at \(label) (\(x), \(y)), got rgba(\(pixel.red), \(pixel.green), \(pixel.blue), \(pixel.alpha))")
    }
}

@Test func appIconShowsNeonPurpleDCCLettersInsideTheCRT() throws {
    let iconURL = repoRoot.appendingPathComponent(appIcon1024Path)
    let image = try loadRGBAImage(at: iconURL)

    try #require(image.width == 1024)
    try #require(image.height == 1024)

    let letterStrokePoints: [(label: String, x: Int, y: Int)] = [
        ("D left stem", 265, 448),
        ("D right arc", 392, 448),
        ("first C left arc", 475, 448),
        ("first C top bar", 545, 366),
        ("second C left arc", 654, 448),
        ("second C top bar", 722, 366),
    ]
    for (label, x, y) in letterStrokePoints {
        let pixel = image.pixel(atX: x, y: y)
        #expect(
            pixel.red >= 165 && pixel.green <= 105 && pixel.blue >= 220 && pixel.alpha == 255,
            "expected neon purple \(label) at (\(x), \(y)), got rgba(\(pixel.red), \(pixel.green), \(pixel.blue), \(pixel.alpha))")
    }

    let hollowCounterCenters: [(label: String, x: Int, y: Int)] = [
        ("inside D", 332, 448),
        ("inside first C", 545, 448),
        ("inside second C", 722, 448),
    ]
    for (label, x, y) in hollowCounterCenters {
        let pixel = image.pixel(atX: x, y: y)
        #expect(
            pixel.red <= 60 && pixel.green <= 40 && pixel.blue <= 80 && pixel.alpha == 255,
            "expected dark CRT glass in hollow counter \(label) at (\(x), \(y)), got rgba(\(pixel.red), \(pixel.green), \(pixel.blue), \(pixel.alpha))")
    }

    let crtGlassMargins: [(label: String, x: Int, y: Int)] = [
        ("above left", 300, 275),
        ("above right", 700, 275),
        ("below left", 300, 620),
        ("below right", 700, 620),
    ]
    for (label, x, y) in crtGlassMargins {
        let pixel = image.pixel(atX: x, y: y)
        #expect(
            pixel.red <= 60 && pixel.green <= 40 && pixel.blue <= 80 && pixel.alpha == 255,
            "expected dark CRT glass margin \(label) at (\(x), \(y)), got rgba(\(pixel.red), \(pixel.green), \(pixel.blue), \(pixel.alpha))")
    }
}
