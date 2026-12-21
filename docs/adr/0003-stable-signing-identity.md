# A stable signing identity keeps the Accessibility grant

The app is ad-hoc signed, so macOS identifies it by the hash of its binary: the designated requirement is `cdhash H"4139e99b…"`, and there is no TeamIdentifier. Every build that changes the binary is therefore a different app to TCC (a clean rebuild or a `touch` reproduces the same bytes and the same hash, so it is source changes that break the grant, not compiling as such). The Accessibility toggle in System Settings stays on, `AXIsProcessTrusted()` returns false, and the brightness keys stop being taken over without any visible cause — the panel line says permission is missing while the switch looks enabled. Signing with a self-signed certificate from the login keychain makes the requirement `identifier "com.kaspi.ScreenControl" and certificate leaf = H"…"`, which holds across builds, so the grant is given once.

This is not release signing: nothing is notarised, nothing is distributed, and the Out of Scope rule about release signing and notarisation still stands.

## Considered Options

- Toggle the grant off and on after every rebuild: works, but it turns the dev loop into System Settings work and hides real permission failures.
- Grant a copy outside DerivedData: does not help, the cdhash changes with every build wherever the bundle lives.
- Keep ad-hoc signing and reset with `tccutil` each time: same manual cost, and it erases the evidence when the cause is something else.
- Buy a Developer ID: unnecessary for personal use, and the notarisation that comes with it is out of scope.

## Consequences

- One-time setup: a self-signed certificate in the login keychain, with its identity pinned in `project.yml` so Xcode and `xcodebuild` both sign the same way.
- The designated requirement changes once, so the existing Accessibility entry must be removed and granted again (`tccutil reset Accessibility com.kaspi.ScreenControl`).
- On a Mac without that certificate the build fails rather than falling back to ad-hoc, because manual signing with a named identity that does not exist has nothing to fall back to; the check records which of the two outcomes a build without the certificate produces, and does not claim a fallback.
- The helper carries the same certificate, so both binaries share one signing identity, but it needs no Accessibility grant of its own. A tool target has no Info.plist, so codesign keeps deriving its identifier from the binary and its requirement stays per-build; that is harmless for the watchdog, and would only matter if the helper ever needed a TCC-protected API.
