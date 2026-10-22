# Use private macOS APIs and ship outside the Mac App Store

Fully disabling a display (removing it from the desktop arrangement) and setting the Main display's brightness have no public API, so the app calls private CoreGraphics/SkyLight and DisplayServices functions. This rules out the Mac App Store; when the app is released it will be distributed as a Developer ID-signed, notarized download, the same way as Lunar, BetterDisplay and MonitorControl.

## Consequences

- A macOS update can break the app without warning; every major macOS release needs a smoke test.
- Release is deferred. Signing, notarization, licence and update mechanism are decided at release time.
- Scope is Apple Silicon on macOS 14+, which keeps a single DDC code path.
