import AppKit
import CoreGraphics
import IOKit

func displayList(_ fetch: (UInt32, UnsafeMutablePointer<CGDirectDisplayID>?, UnsafeMutablePointer<UInt32>?) -> CGError) -> [CGDirectDisplayID] {
    var count: UInt32 = 0
    _ = fetch(0, nil, &count)
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    _ = fetch(count, &ids, &count)
    return Array(ids.prefix(Int(count)))
}

func screenNames() -> [CGDirectDisplayID: String] {
    var names: [CGDirectDisplayID: String] = [:]
    for screen in NSScreen.screens {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { continue }
        names[number.uint32Value] = screen.localizedName
    }
    return names
}

func describe(_ id: CGDirectDisplayID, names: [CGDirectDisplayID: String]) {
    print("  id \(id) name=\(names[id] ?? "-") builtin=\(CGDisplayIsBuiltin(id)) active=\(CGDisplayIsActive(id)) online=\(CGDisplayIsOnline(id)) mirrored=\(CGDisplayIsInMirrorSet(id))")
    print("     vendor=\(CGDisplayVendorNumber(id)) model=\(CGDisplayModelNumber(id)) serial=\(CGDisplaySerialNumber(id)) pixels=\(CGDisplayPixelsWide(id))x\(CGDisplayPixelsHigh(id))")
}

func properties(_ service: io_registry_entry_t) -> [String: Any] {
    var unmanaged: Unmanaged<CFMutableDictionary>?
    IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0)
    return unmanaged?.takeRetainedValue() as? [String: Any] ?? [:]
}

func describe(service: io_registry_entry_t, className: String) {
    var entryID: UInt64 = 0
    IORegistryEntryGetRegistryEntryID(service, &entryID)
    let props = properties(service)
    print("  [\(className)] entryID=\(entryID)")
    for key in ["Location", "IOLocation", "external", "built-in", "AppleDisplayLocation", "IODisplayLocation", "DisplayBuiltIn", "IOService", "Default", "IOPowerManagement"] {
        if let value = props[key], key != "IOPowerManagement" { print("     \(key) = \(value)") }
    }
    if let attributes = props["DisplayAttributes"] as? [String: Any] {
        let product = attributes["ProductAttributes"] as? [String: Any] ?? [:]
        for key in ["LegacyManufacturerID", "ManufacturerID", "ProductID", "SerialNumber", "ProductName", "YearOfManufacture", "AlphanumericSerialNumber"] {
            print("     ProductAttributes.\(key) = \(product[key] ?? "-")")
        }
        print("     DisplayAttributes keys = \(attributes.keys.sorted())")
    }
    print("     property keys = \(props.keys.sorted().prefix(40))")
}

func dumpClass(_ className: String) {
    var iterator: io_iterator_t = 0
    guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(className), &iterator) == KERN_SUCCESS else {
        print("  [\(className)] no match"); return
    }
    var found = 0
    while case let service = IOIteratorNext(iterator), service != 0 {
        describe(service: service, className: className)
        IOObjectRelease(service)
        found += 1
    }
    IOObjectRelease(iterator)
    if found == 0 { print("  [\(className)] none") }
}

let names = screenNames()
print("== CoreGraphics ==")
for (title, fetch) in [("online", CGGetOnlineDisplayList), ("active", CGGetActiveDisplayList)] as [(String, (UInt32, UnsafeMutablePointer<CGDirectDisplayID>?, UnsafeMutablePointer<UInt32>?) -> CGError)] {
    let ids = displayList(fetch)
    print("\(title): \(ids)")
    if title == "online" { ids.forEach { describe($0, names: names) } }
}
print("== IORegistry ==")
["AppleCLCD2", "IOMobileFramebufferShim", "DCPAVServiceProxy", "IOMobileFramebufferAP", "AppleDisplayCrossbar", "IODisplayConnect"].forEach(dumpClass)
