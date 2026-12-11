import AppKit
import Brightness
import BrightnessAdapters
import BrightnessKeysAdapters
import DisplayKernel

func usage() -> Never {
    print("""
    usage: IndicatorCheck [--display <id>] show <percent> [software]
           IndicatorCheck [--display <id>] repeat <p1> <p2> <p3> [interval seconds]
           IndicatorCheck cycle
           IndicatorCheck [--display <id>] hold <percent>
    """)
    exit(2)
}

@MainActor
func percent(_ text: String) -> BrightnessLevel {
    guard let value = Double(text) else { usage() }
    return BrightnessLevel(value / 100)
}

@MainActor
func target(_ requested: DisplayID?) -> DisplayID {
    let fallback = NSScreen.screens.first?.displayID
    guard let id = requested ?? ScreenCursorDisplays().displayUnderCursor() ?? fallback else {
        print("no display")
        exit(1)
    }
    print("target display id=\(id.rawValue)")
    return id
}

@MainActor
func pause(seconds: Double) async {
    try? await Task.sleep(for: .milliseconds(Int(seconds * 1000)))
}

@MainActor
func lingerUntilHidden() async {
    await pause(seconds: 2.5)
    NSApplication.shared.terminate(nil)
}

@MainActor
func makePresenter() -> IndicatorPresenter {
    IndicatorPresenter(
        window: ScreenIndicatorWindowing(frames: ScreenDisplayFrames()),
        scheduler: TaskBrightnessScheduler()
    )
}

@MainActor
func run(_ presenter: IndicatorPresenter, _ arguments: [String], requested: DisplayID?) async {
    guard let verb = arguments.first else { usage() }
    switch verb {
    case "show":
        guard arguments.count >= 2 else { usage() }
        let id = target(requested)
        presenter.show(percent(arguments[1]), on: id, mode: arguments.contains("software") ? .softwareDimming : .hardware)
        await lingerUntilHidden()
    case "repeat":
        guard arguments.count >= 4 else { usage() }
        let id = target(requested)
        let interval = arguments.count >= 5 ? Double(arguments[4]) ?? 1 : 1
        for (index, text) in arguments[1...3].enumerated() {
            if index > 0 { await pause(seconds: interval) }
            presenter.show(percent(text), on: id, mode: .hardware)
        }
        await lingerUntilHidden()
    case "cycle":
        for screen in NSScreen.screens {
            guard let id = screen.displayID else { continue }
            print("target display id=\(id.rawValue) name=\(screen.localizedName)")
            presenter.show(BrightnessLevel(0.56), on: id, mode: .hardware)
            await pause(seconds: 2)
        }
        await lingerUntilHidden()
    case "hold":
        guard arguments.count >= 2 else { usage() }
        presenter.show(percent(arguments[1]), on: target(requested), mode: .hardware)
    default:
        usage()
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)

    var arguments = Array(CommandLine.arguments.dropFirst())
    var requested: DisplayID?
    if arguments.first == "--display", arguments.count >= 2, let raw = UInt32(arguments[1]) {
        requested = DisplayID(raw)
        arguments.removeFirst(2)
    }
    let presenter = makePresenter()

    Task { @MainActor in
        await run(presenter, arguments, requested: requested)
    }
    app.run()
}
