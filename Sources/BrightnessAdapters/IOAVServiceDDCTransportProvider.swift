import CoreGraphics
import DisplayKernel
import Foundation
import IOKit

private typealias CreateWithService = @convention(c) (CFAllocator?, io_service_t) -> UnsafeMutableRawPointer?
private typealias TransferI2C = @convention(c) (UnsafeMutableRawPointer?, UInt32, UInt32, UnsafeMutableRawPointer?, UInt32) -> Int32

private struct IOAVServiceSymbols {
    let createWithService: CreateWithService
    let writeI2C: TransferI2C
    let readI2C: TransferI2C
}

private let libraryPaths = [
    "/System/Library/Frameworks/IOKit.framework/IOKit",
    "/System/Library/Frameworks/CoreDisplay.framework/CoreDisplay",
]

private func resolve(_ name: String) -> UnsafeMutableRawPointer? {
    libraryPaths.lazy.compactMap { dlopen($0, RTLD_LAZY) }.compactMap { dlsym($0, name) }.first
}

private let ioAVServiceSymbols: IOAVServiceSymbols? = {
    guard let create = resolve("IOAVServiceCreateWithService"),
          let write = resolve("IOAVServiceWriteI2C"),
          let read = resolve("IOAVServiceReadI2C") else { return nil }
    return IOAVServiceSymbols(
        createWithService: unsafeBitCast(create, to: CreateWithService.self),
        writeI2C: unsafeBitCast(write, to: TransferI2C.self),
        readI2C: unsafeBitCast(read, to: TransferI2C.self)
    )
}()

private struct DisplayProduct: Equatable {
    let vendor: UInt32
    let model: UInt32
    let serial: UInt32

    init(vendor: UInt32, model: UInt32, serial: UInt32) {
        self.vendor = vendor
        self.model = model
        self.serial = serial
    }

    init(display id: DisplayID) {
        self.init(
            vendor: CGDisplayVendorNumber(id.rawValue),
            model: CGDisplayModelNumber(id.rawValue),
            serial: CGDisplaySerialNumber(id.rawValue)
        )
    }

    init?(registryEntry entry: io_registry_entry_t) {
        let attributes = IORegistryEntryCreateCFProperty(entry, "DisplayAttributes" as CFString, kCFAllocatorDefault, 0)
        guard let product = (attributes?.takeRetainedValue() as? [String: Any])?["ProductAttributes"] as? [String: Any] else { return nil }
        func number(_ key: String) -> UInt32 {
            UInt32(truncatingIfNeeded: (product[key] as? NSNumber)?.uint64Value ?? 0)
        }
        self.init(vendor: number("LegacyManufacturerID"), model: number("ProductID"), serial: number("SerialNumber"))
    }
}

private enum AVServiceRegistry {
    private static let framebufferNames: Set<String> = ["AppleCLCD2", "IOMobileFramebufferShim"]
    private static let proxyName = "DCPAVServiceProxy"

    static func externalProxy(matching product: DisplayProduct) -> io_service_t? {
        var iterator: io_iterator_t = 0
        let options = IOOptionBits(kIORegistryIterateRecursively)
        guard IORegistryCreateIterator(kIOMainPortDefault, kIOServicePlane, options, &iterator) == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }
        var framebufferMatches = false
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            defer { IOObjectRelease(entry) }
            let name = name(of: entry)
            if framebufferNames.contains(name) {
                framebufferMatches = DisplayProduct(registryEntry: entry) == product
            } else if name == proxyName, framebufferMatches, isExternal(entry) {
                IOObjectRetain(entry)
                return entry
            }
        }
        return nil
    }

    private static func name(of entry: io_registry_entry_t) -> String {
        var buffer = [CChar](repeating: 0, count: 128)
        IORegistryEntryGetName(entry, &buffer)
        return String(decoding: buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }

    private static func isExternal(_ entry: io_registry_entry_t) -> Bool {
        let location = IORegistryEntryCreateCFProperty(entry, "Location" as CFString, kCFAllocatorDefault, 0)
        return (location?.takeRetainedValue() as? String) == "External"
    }
}

private final class IOAVServiceTransport: DDCTransport, @unchecked Sendable {
    private static let chipAddress: UInt32 = 0x37
    private static let writeDataAddress: UInt32 = 0x51
    private static let readDataAddress: UInt32 = 0

    private let service: UnsafeMutableRawPointer
    private let symbols: IOAVServiceSymbols

    init(service: UnsafeMutableRawPointer, symbols: IOAVServiceSymbols) {
        self.service = service
        self.symbols = symbols
    }

    deinit {
        Unmanaged<CFTypeRef>.fromOpaque(service).release()
    }

    func write(_ payload: [UInt8]) -> Bool {
        var bytes = payload
        return symbols.writeI2C(service, Self.chipAddress, Self.writeDataAddress, &bytes, UInt32(bytes.count)) == KERN_SUCCESS
    }

    func read(count: Int) -> [UInt8]? {
        var buffer = [UInt8](repeating: 0, count: count)
        guard symbols.readI2C(service, Self.chipAddress, Self.readDataAddress, &buffer, UInt32(count)) == KERN_SUCCESS else { return nil }
        return buffer
    }
}

struct IOAVServiceDDCTransportProvider: DDCTransportProvider {
    func transport(for id: DisplayID) -> DDCTransport? {
        guard let symbols = ioAVServiceSymbols, CGDisplayIsBuiltin(id.rawValue) == 0,
              let proxy = AVServiceRegistry.externalProxy(matching: DisplayProduct(display: id)) else { return nil }
        defer { IOObjectRelease(proxy) }
        guard let service = symbols.createWithService(kCFAllocatorDefault, proxy) else { return nil }
        return IOAVServiceTransport(service: service, symbols: symbols)
    }
}
