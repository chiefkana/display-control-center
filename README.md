<p align="center">
  <img src="docs/brand/icon-256.png" width="128" height="128" alt="Display Control Center">
</p>

<h1 align="center">Display Control Center</h1>

<p align="center">
  macOS menu bar utility to turn connected displays off and on without unplugging cables, and control brightness across built-in and external screens.
</p>

<p align="center">
  <a href="https://github.com/chiefkana/display-control-center/releases"><img src="https://img.shields.io/github/v/release/chiefkana/display-control-center?style=flat-square&color=bf40ff" alt="Release"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-262420?style=flat-square" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Apple_Silicon-only-262420?style=flat-square" alt="Apple Silicon">
  <img src="https://img.shields.io/badge/Swift-6.0-262420?style=flat-square" alt="Swift 6">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-AGPLv3-262420?style=flat-square" alt="AGPLv3"></a>
</p>

---

macOS has no way to turn off a laptop's built-in screen while the lid is open, or disable one monitor in a multi-display desk setup without pulling a cable. It also ignores keyboard brightness keys on most third-party external displays. Display Control Center puts both controls in one menu bar panel.

Buy me a coffee so a clanker would do the job at my expense: [Boosty](https://boosty.to/chiefkana/purchase/4235593?ssource=DIRECT&share=subscription_link)

## What it does

- **Disable / enable displays.** Turns any connected built-in or external display off and removes it from the desktop arrangement so windows move to the remaining screens. Disabled displays stay in the panel (dimmed, with an Enable button) until you turn them back on or unplug them.
- **Last-display lock and rescue.** You can never turn off the last enabled display. If you unplug the only enabled display while others are disabled, the app automatically re-enables one (the built-in panel if present, otherwise the most recently disabled external display).
- **Hardware and software brightness.** Controls the built-in backlight via DisplayServices, external backlights over DDC/CI (`VCP 0x10` via `IOAVService`) where supported, and falls back to gamma software dimming (10% floor, remembered per display identity across wake/replug/relaunch) on adapters or displays without DDC.
- **Clean release on quit.** Quitting resets gamma dimming and restores every hardware-controlled display back to the brightness it had when the app took it over. Relaunching puts your levels back unless you changed brightness with macOS while the app was closed.
- **Keyboard brightness keys.** Captures the media brightness keys for whichever enabled display currently holds the cursor, stepping by `1/32` per press (`1/128` with `Option+Shift`) with an on-screen indicator on that display.
- **Event-driven.** No polling loops. Drag throttling (`50 ms`) applies only to DDC writes; built-in and software-dimmed sliders update immediately.

## Safety net (what if it crashes?)

Disabling a display through SkyLight persists after a process dies. To avoid leaving a black screen behind:

1. Normal quit, logout, shutdown, and `SIGTERM`/`SIGINT`/`SIGHUP` re-enable every known display before exit.
2. Launching the app re-enables every known display.
3. Crash signals (`SIGSEGV`, `SIGBUS`, `SIGILL`, `SIGTRAP`, `SIGABRT`) run a best-effort restore hook before re-raising.
4. A separate background watchdog helper (`ScreenControlWatchdog`, registered via `SMAppService`) receives a heartbeat over XPC every 2 seconds. If the app exits for any reason (including `kill -9`), it restores all displays within 1 second. If the app freezes for 10 seconds, it restores them too. The helper never relaunches the app.

## Install

1. Download `DisplayControlCenter-v1.0.0.zip` from [Releases](https://github.com/chiefkana/display-control-center/releases) and unzip it.
2. Move `Display Control Center.app` to `/Applications`.
3. This build is self-signed and not Apple-notarized (personal tool, no paid Developer ID), so clear quarantine once:
   ```bash
   xattr -cr "/Applications/Display Control Center.app"
   ```
4. Launch the app.
5. For keyboard brightness keys, allow **Display Control Center** in **System Settings → Privacy & Security → Accessibility** when prompted.
6. If macOS asks about background items, approve the watchdog helper in **System Settings → General → Login Items**.

## Building from source

Requires macOS 14+ on Apple Silicon, Xcode, and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
# Run unit tests (Swift Testing)
swift test

# Generate the Xcode project
xcodegen generate
```

**Note on code signing:** `project.yml` pins a local self-signed certificate named `ScreenControl Local Signing` so your Accessibility grant survives rebuilds (see [ADR 0003](docs/adr/0003-stable-signing-identity.md) and [checks/6.2-signing-identity.md](checks/6.2-signing-identity.md)). If you don't want to create that certificate, override the signing settings on the command line for an ad-hoc build:

```bash
xcodebuild -project ScreenControl.xcodeproj -scheme ScreenControl \
  -configuration Release -derivedDataPath DerivedData \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="-" build
```

With the local certificate installed in your login keychain:

```bash
xcodebuild -project ScreenControl.xcodeproj -scheme ScreenControl \
  -configuration Release -derivedDataPath DerivedData build
```

The built app lands at `DerivedData/Build/Products/Release/Display Control Center.app`.

## Internals

The codebase is split into hexagonal Swift package targets (`DisplayKernel`, `DisplayPower`, `Brightness`, `BrightnessKeys`, `SafetyNet`, and their `*Adapters` / `App` targets). Domain targets import Foundation only; private Apple APIs live exclusively behind adapter ports.

| Area | API |
|---|---|
| Display power | SkyLight (`CGSConfigureDisplayEnabled`) |
| Display catalog | CoreGraphics + IOKit physical connection lookup |
| Built-in brightness | `DisplayServices.framework` (`DisplayServicesGet/SetBrightness`) |
| External brightness | DDC/CI `VCP 0x10` over `IOAVService` (off the main actor) |
| Software dimming | `CGSetDisplayTransferByFormula` / `CGDisplayRestoreColorSyncSettings` |
| Brightness keys | `CGEvent.tapCreate` (`NX_SYSDEFINED`) + `AXIsProcessTrusted` |
| Watchdog | `SMAppService` LaunchAgent + `NSXPCConnection` heartbeat |

Design notes live in [docs/adr](docs/adr), requirements in [docs/requirements.md](docs/requirements.md), and domain terminology in [CONTEXT.md](CONTEXT.md).

## What it does not do

- Intel Macs or macOS earlier than 14
- Apple Studio Display / Pro Display XDR hardware brightness
- True Tone or automatic brightness modes
- App Store distribution or Apple notarization

## License

[GNU Affero General Public License v3.0](LICENSE)
