# Screen Control – Plan

Each task runs the workflow in CLAUDE.md. Status: `todo` · `doing` · `done`.
Milestones 2–4 are refined into tasks when they start.

## Milestone 1 – Display Power end to end

| # | Task | REQs | Kind | Status |
|---|------|------|------|--------|
| 1.1 | Scaffold Swift package: `DisplayKernel`, `DisplayPower`, test target, strict concurrency | – | infra | done |
| 1.2 | Domain: display list — connected displays, Disabled displays kept listed, unplug forgets Disabled state | 01, 08 | domain | done |
| 1.3 | Use case: toggle display with the Last enabled display rule | 02, 03, 04, 06 | domain | done |
| 1.4 | Use case: handle displays changed, including the Rescue; calls `DisplayList.forgetUnplugged()` on every change | 05, 06, 08 | domain | done |
| 1.5 | Use case: restore all displays (launch and quit) | 10, 12 | domain | done |
| 1.6 | Adapter: display catalog — CoreGraphics list, names, resolution, change events, IOKit physical connection | 01, 08, 26 | adapter | done |
| 1.7 | Adapter: SkyLight power switch | 02, 03, 07, 08 | adapter | done |
| 1.8 | App shell (XcodeGen project.yml): menu bar panel, display rows, toggles, Open Window, quit/signal hooks, composition root | 01, 04, 10, 12, 40 | app | done |

### Split requirements

A REQ split across tasks is met only when every listed part is done.

- **REQ-01**
  - 1.2: domain rules (Disabled displays stay listed, unplug removes the row) and the `forgetUnplugged()` operation; 1.4 triggers it so REQ-08 holds.
  - 1.6: the catalog reports Disabled displays that macOS no longer lists as active, drops any unplugged display, and persists known displays so a cold launch still lists a Disabled display.
  - 1.6: a Disabled built-in leaves the CG online list and its registry entry has no ProductAttributes, so the catalog lists it by kind with a zero identity; not while the lid is closed.
  - 1.8: UI (dimmed row, enable button, Main/External tag, resolution); the name stays through Disabled. The slider comes in Milestone 3.
- **REQ-02, REQ-03**
  - 1.3: domain state and the power-switch call.
  - 1.7: manual check that the display leaves/joins the desktop arrangement and windows move.
- **REQ-04**
  - 1.3: rejection and the `DisplayList.canDisable` query.
  - 1.8: the toggle is rendered locked from `canDisable`.
- **REQ-06**
  - 1.3: toggling one display never changes another.
  - 1.4: tests assert reconnect and wake never ask the power switch to disable.
  - 1.5: tests assert launch never asks the power switch to disable.
  - 1.8: wires the launch call, so the launch part is met only then.
- **REQ-08**
  - 1.2, 1.4: the domain forgets an unplugged Disabled display and enables a reconnected one.
  - 1.6: the catalog drops a Disabled display on unplug; unplug and replug fire change events.
  - 1.7: the power switch enables the replugged display.
  - 1.8: a replugged display rejects enable (1001) for ~4 s and no event follows, so the app re-runs `HandleDisplaysChanged` every 250 ms for up to 10 s after a failed change, stopping at success; then it shows the error and the enable button. Measure how long `complete` blocks the main actor.
  - 1.8: during sleep the catalog reports every display out of the arrangement, so the app ignores display changes between `willSleep` and `didWake`.
  - 1.8: CG reconfiguration callbacks only arrive under `NSApplication.run()`, not a bare `RunLoop`.
- **REQ-10**
  - 1.5: `RestoreAllDisplays` enables every display, including every known id the catalog does not list, ignoring failures for those.
  - 1.8: quit, logout, shutdown and SIGTERM/SIGINT/SIGHUP hooks call it; the composition root wires `KnownDisplayRecordIDs`.
- **REQ-12**
  - 1.5: `RestoreAllDisplays` enables a display still off after a crash, even with empty memory.
  - 1.6: persisted known displays give a display left Disabled an id to enable after a crash, even when the catalog omits it.
  - 1.8: the composition root calls it on launch.
- **REQ-26**
  - 1.6: the catalog refreshes on CG, IOKit and wake events only; after an IOKit or wake event it re-reads the registry every 250 ms for at most 10 s while it settles, then no timer runs.
  - Milestone 3: brightness adds no polling.

## Milestone 2 – Safety Net

| # | Task | REQs | Kind | Status |
|---|------|------|------|--------|
| 2.1 | Domain `SafetyNet`: `Watchdog` (restore on app exit, restore after 10 s without heartbeat, start with app running or not) and `Heartbeat` (send every 2 s) | 13, 14, 15, 16 | domain | done |
| 2.2 | Adapter: crash signal hook that enables every known display, then re-raises | 11 | adapter | done |
| 2.3 | Launch at login: port in `DisplayPowerApp`, panel toggle, SMAppService adapter | 41 | app | done |
| 2.4 | Safety net adapters: suspending-clock `WorkScheduler`, process exit watch, XPC heartbeat channel (client + listener), running-app lookup | 13, 14, 16 | adapter | done |
| 2.5 | Watchdog helper: `WatchdogHelper` session logic in `SafetyNetAdapters` (start, beat from the connection's pid, exit watch), helper executable composing it with `CrashSafeDisplayEnabler` (known displays from the app's defaults domain), LaunchAgent plist and XcodeGen target embedded in the app bundle, no launch API | 13–17 | app | done |
| 2.6 | Compose in the app: start `Heartbeat` over XPC, register the helper with SMAppService (LaunchAgent fallback per ADR 0002), install `CrashHook`, helper accepts connections only from the real app; manual check script | 10–17, 41 | app | done |

### Split requirements

- **REQ-13, REQ-14, REQ-16**
  - 2.1: the policy: exit restores at once, silence for 10 s restores, start restores when the app is not running and watches when it is.
  - 2.4: process exit and XPC adapters; the silence timer runs on the suspending clock so sleep never counts as silence (REQ-07).
  - 2.5: the helper wires them; a new XPC connection starts an exit watch on its pid.
  - 2.6: manual check: SIGKILL, SIGSTOP freeze, `kill` the helper.
- **REQ-15**
  - 2.1: the policy has no launch port.
  - 2.5: the helper imports no launch API.
- **REQ-17**
  - 2.5: displays are disabled `forSession`, and the helper restores on login when the app is not running.
- **REQ-26**
  - The 2 s heartbeat is the one allowed timer; it is required by REQ-14.

## Milestone 3 – Brightness

| # | Task | REQs | Kind | Status |
|---|------|------|------|--------|
| 3.1 | Domain `Brightness`: `BrightnessLevel`, ports (`HardwareBrightness`, `SoftwareDimmer`, `DimmingMemory`), `SetBrightness` (Hardware brightness when controllable, else Software dimming with the 10% floor and memory), `CurrentBrightness` | 20, 21, 22, 23, 24 | domain | done |
| 3.2 | Domain: `DragThrottle` (at most one command per 50 ms per display, always the final value) and `ReapplyDimming` | 21, 24 | domain | done |
| 3.3 | Adapter: Main display Hardware brightness through DisplayServices | 20 | adapter | done |
| 3.4 | Adapter: External display Hardware brightness over DDC (IOAVService, VCP 0x10), capability detection, off the main actor | 21 | adapter | done |
| 3.5 | Adapter: gamma Software dimmer, UserDefaults dimming memory, routing `HardwareBrightness` to the Main display adapter first, then the DDC adapter | 22, 23, 24 | adapter | done |
| 3.6 | App model and views: slider per row (level, Software dimming marker, locked on Disabled displays), throttled drag, reapply dimming after enable, wake, display change and launch, DDC probe on launch, wake and display change, brightness errors in the panel | 20–25 | app | done |
| 3.7 | Composition root: DisplayServices, DDC, gamma, routed brightness, dimming memory keyed by display identity, schedulers, probe and failure wiring; when the DDC probe finds an External display controllable, clear its leftover gamma dimming (reapply ran before the probe finished); end-to-end manual check and idle check | 20–26 | app | done |

### Split requirements

- **REQ-20:** 3.1 routing and tests with fakes; 3.3 DisplayServices adapter and manual check; 3.6 slider; 3.7 wiring and end-to-end check.
- **REQ-21:** 3.1 routing; 3.2 throttle (50 ms, final value); 3.4 DDC adapter and manual check.
- **REQ-22:** 3.1 fallback when Hardware brightness is not controllable; 3.5 gamma dimmer; 3.6 UI marker; 3.7 wiring. Decision: routing is by claim, not by kind; the DDC probe set in 3.7 contains External displays only, and a Main display whose DisplayServices call cannot change brightness falls back to Software dimming instead of having no slider.
- **REQ-23:** 3.1 the 10% floor applies to Software dimming only.
- **REQ-24:** 3.1 remembers the level; 3.2 `ReapplyDimming`; 3.5 persistent memory; 3.6 calls it after enable, wake, any display change and launch; 3.7 supplies the persistent memory.
- **REQ-25:** 3.6 greyed slider that ignores input on a Disabled display.
- **REQ-26:** brightness adds no polling: the throttle schedules only while a drag is in flight (3.2), and 3.7 has a manual idle check.

## Milestone 4 – Brightness Keys

| # | Task | REQs | Kind | Status |
|---|------|------|------|--------|
| 4.1 | Domain `BrightnessKeys`: `KeyStep` (1/16, Option+Shift 1/64), `HandleBrightnessKey` (display under the cursor, skip Disabled displays, step the current level, set it, show the indicator, report whether the key was consumed) | 30, 31, 32, 33 | domain | done |
| 4.2 | Adapter: media key event tap (brightness up and down), Accessibility permission check and prompt, cursor-to-display lookup | 30 | adapter | done |
| 4.3 | Adapter: on-screen indicator overlay on the affected display | 32 | adapter | done |
| 4.4 | App: permission state and prompt line in the panel (refreshed on panel open and app activation, never polled), composition (the app runs as an agent app; the indicator scheduler is `TaskBrightnessScheduler` from the composition root), end-to-end manual check | 30–33 | app | done |

### Split requirements

- **REQ-30:** 4.1 chooses the Enabled display under the cursor; 4.2 taps the keys and asks for Accessibility permission; 4.4 shows the permission state and wires it.
- **REQ-31:** 4.1 steps of 1/16 and 1/64 with Option+Shift; 4.2 reads the modifier flags from the event.
- **REQ-32:** 4.1 asks the indicator port to show the new level on the affected display; 4.3 draws it.
- **REQ-33:** 4.1 never changes a Disabled display and lets the key through; 4.4 has the manual check.
- **Decision (4.1, refined in 4.4):** a failure known at press time (hardware or gamma error) consumes the key, shows no indicator and no message. A DDC write is asynchronous, so a later write failure still reaches the panel's brightness message. Revoked Accessibility is noticed on the next panel open or app activation: the tap is removed and the panel shows the permission line again.
- **REQ-26:** the event tap is event driven; no timers, and the indicator hides through one scheduled work that exists only while it is visible.

## Milestone 5 – Brightness release on quit

| # | Task | REQs | Kind | Status |
|---|------|------|------|--------|
| 5.1 | Domain `Brightness`: per-display `BrightnessClaim` (`own` and `app` levels), `ClaimedHardwareBrightness` capture on the first command and update on later ones, the launch rule (re-apply `app` when the display still holds `own`, otherwise adopt the display's level), `ReleaseHardwareBrightness` (quit commands `own`), and the `BrightnessClaims` port | 27 | domain | done |
| 5.2 | Adapter and app: `UserDefaultsBrightnessClaims` keyed by display identity and resolving to the displays the app currently sees, capture wired into the hardware path, the launch rule after every probe cycle while awake (launch, wake, enable, display change all lead there), release in `shutdown()`, manual check | 27 | adapter+app | done |

### Split requirements

- **REQ-27**
  - 5.1: the record, the capture rule, the launch rule and the release rule, tested through fakes.
  - 5.2: the persistent store, the model and composition wiring, and the manual check.
- **Decisions**
  - The release covers Hardware brightness; Software dimming is already released by resetting the gamma transfer (check 3.7). Hardware brightness is the display's own value, so the app needs a record of it; Software dimming exists only because the app made it, so its memory stays authoritative (REQ-24).
  - The record compares levels within 0.01, one DDC step: float noise and DDC quantisation must not read as a change by someone else, and every key step (1/64 at the finest) reads as one.
  - A brightness change made outside the app while it runs is released at quit like the app's own level: the app owns a display from the moment it takes it over, and it reads the display only on the events it already has. A display change, wake or enable that follows the external change makes the app adopt it instead. Known limit, documented in the check.
  - No release after a crash or SIGKILL: no quit path runs. This matches the current gamma behaviour (the crash hook covers display power only, REQ-11).
  - A display the app never changed has no record and is left alone, at quit and at launch.
  - When the display's own level cannot be read at the first command, no record is made: there is no `own` to release, and recording the app's own level as `own` would make the release a silent no-op.
  - The command that releases is the same hardware path as the slider, so a DDC write stays asynchronous; a release that fails is ignored, like `RestoreDimming`.
  - The launch rule runs after every probe cycle **while awake** (a probe that finishes after sleep began is dropped, and the wake probe runs the rule), because a DDC display cannot be read before its probe: at launch, and again on wake, enable and display change. It must therefore be safe to run more than once: a display that holds the app's level keeps its record untouched, and only a level that is neither `own` nor `app` (a change by someone else) is adopted. Keeping the record for the app's own level is also what makes the release work after a crash, where no release ran and the display is still at `app`.
  - A claim is keyed by display identity, and `claimedDisplayIDs()` resolves those keys against the displays the app currently sees, so a display that comes back on a new display id is still found (REQ-24 needs the same for Software dimming). A claim for a display that is not connected is kept but not enumerated: there is nothing to read or set.

## Milestone 6 – Accessibility trust

| # | Task | REQs | Kind | Status |
|---|------|------|------|--------|
| 6.1 | Panel: the permission line names the stale grant, so an already-enabled Screen Control is not a dead end (switch it off and on again, or reset it); tests and check 4.4 | 30 | app | done |
| 6.2 | Signing: a stable self-signed identity so macOS stops identifying the app by its binary hash and the Accessibility grant survives a rebuild; ADR 0003, project.yml for the app and the helper, manual check | 30 | infra | done |

### Split requirements

- **REQ-30**
  - 4.2, 4.4: the app asks for Accessibility permission, and the panel shows the state, refreshed on panel open and app activation only (never polled).
  - 6.1: the state the user meets when the grant exists but does not match the running build. The app cannot read the System Settings toggle — `AXIsProcessTrusted()` is all macOS offers — so the line is the only place to explain the mismatch, and it must stay short enough for the 320 pt panel.
  - 6.2: removes the cause of that mismatch. See ADR 0003.
- **Decisions**
  - 6.1 changes the wording only: the prompt is still asked once, and the state is still refreshed on panel open and app activation. Check 4.4 gains the same explanation in its Known limits and a step that records how an existing grant behaves across a rebuild.
  - 6.2 is setup, not behaviour: once the identity is pinned, building needs the certificate (manual signing with a missing identity fails instead of falling back to ad-hoc), so the certificate is a one-time prerequisite. No test can assert a TCC grant, so the manual check is the verification, and it records which identity the build used.

## Milestone 7 – Live Trust Refresh, Smooth Slider & Branding

| # | Task | REQs | Kind | Status |
|---|------|------|------|--------|
| 7.1 | Accessibility live refresh: observe `NSWindow.didBecomeKeyNotification` (reliable on `MenuBarExtra` popover reopen) and `DistributedNotificationCenter` `com.apple.accessibility.api` (instant update when toggled in System Settings, no polling); composition guards and check 4.4 update | 26, 30 | app | done |
| 7.2 | Smooth panel slider: throttle only DDC-controlled displays (50 ms, REQ-21) while Main display and Software dimming drags send immediately, and prefer `DisplayServicesSetBrightnessSmooth` (falling back to `DisplayServicesSetBrightness`) on the Main display; tests and composition guard | 20, 21, 22, 26 | adapter+app | done |
| 7.3 | Branding, display name and hygiene: wire `docs/brand/icon-*.png` into `App/ScreenControl/Assets.xcassets/AppIcon.appiconset`, set `CFBundleDisplayName` to `Screen Control` and `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon` in `project.yml` (keeping `display.2` in the menu bar), add `.DS_Store` to `.gitignore`, and pin the `UserDefaultsBrightnessClaims` `displays:` resolver in `BrightnessReleaseCompositionGuardTests` | 30, 40 | infra+app | done |
| 7.4 | Fix Main display brightness (`DisplayServicesSetBrightness`, removing `DisplayServicesSetBrightnessSmooth` which takes a relative delta) and halve key steps (`1/32`, Option+Shift `1/128`, REQ-31); update tests and check 4.4 | 20, 31 | domain+adapter | done |
| 7.5 | Fix macOS AppIcon Liquid Glass sizing: place the retro CRT inside Apple's standard `824×824` centered squircle tile (`x=100, y=100, rx=185.4`, ~62% opaque on `1024×1024`) so macOS 26/27 stops shrinking it inside a gray squircle container; regenerate `AppIcon.appiconset` PNGs and add a pixel-bounds guard test | 40 | infra+app | done |

### Split requirements

- **REQ-26, REQ-30 (7.1):** `MenuBarExtra(.window)` in an agent app (`LSUIElement = YES`) does not reliably re-fire SwiftUI `.onAppear` or `NSApplication.didBecomeActiveNotification` on reopen. Observing `NSWindow.didBecomeKeyNotification` and `DistributedNotificationCenter` `com.apple.accessibility.api` refreshes permission purely from system events with zero timers or polling.
- **REQ-20, REQ-21, REQ-22 (7.2):** the 50 ms drag throttle is required only for External DDC displays (REQ-21). Passing a `shouldThrottle: (DisplayID) -> Bool` predicate (`{ ddc.isControllable($0) }` in composition) sends Main display and Software dimming slider drags immediately with zero scheduled work. On the Main display, `SystemDisplayServicesDriver` prefers `DisplayServicesSetBrightnessSmooth` and falls back to `DisplayServicesSetBrightness`.
- **REQ-30, REQ-40 (7.3):** `CFBundleDisplayName = "Screen Control"` makes the app appear with a space in System Settings > Accessibility and Finder. `AppIcon` uses the retro CRT vector assets from `docs/brand/`; the menu bar stays `display.2`. Also closes the non-blocking guard observation from task 5.2 and ignores `.DS_Store`.
- **REQ-20, REQ-31 (7.4):** empirical hardware probe proved `DisplayServicesSetBrightnessSmooth` takes a relative delta rather than an absolute level (setting 0.395 from 0.375 resulted in 0.770), so `SystemDisplayServicesDriver` must use `DisplayServicesSetBrightness` only (keeping 7.2's DDC-only slider throttling intact). Key steps are halved from `1/16` / `1/64` to `1/32` / `1/128` for finer key control; the `0.01` claim tolerance from Milestone 5 still compares against macOS's own native fine step (`1/64`) when the app is not running.
- **REQ-40 (7.5):** macOS 26/27 Liquid Glass wraps non-squircle floating icons in a gray container and shrinks the artwork. Fitting the AppIcon into Apple's standard `824×824` squircle tile at `(100, 100)` (`rx=185.4`, ~61.9% opaque on `1024×1024`) matches native macOS apps and removes the gray container. The horizontal lockup (`screen-control-logo.svg`) keeps the unboxed CRT mark.

## Milestone 8 – Display Control Center Branding & Neon Purple DCC Icon

| # | Task | REQs | Kind | Status |
|---|------|------|------|--------|
| 8.1 | Rename user-facing app name to `Display Control Center`: `CFBundleDisplayName` in `project.yml`, `MenuBarExtra` title, `MainWindow` title, permission and login-items messages; update tests and checks | 30, 40, 41 | app | done |
| 8.2 | Retro CRT AppIcon with fullscreen neon-purple `DCC` in `Exo 2 Black 900 Italic`: bake exact `Exo2-BlackItalic.ttf` vector `<path>` outlines into `docs/brand/generate-logo.py`, render `DCC` fullscreen in neon purple (`#BF40FF`) on dark scanlined CRT glass inside the same retro computer and `824×824` macOS squircle tile, update lockup wordmark to `DISPLAY CONTROL CENTER`, regenerate `AppIcon.appiconset` PNGs, and add pixel tests for both the letters and their hollow counters | 40 | infra+app | done |
| 8.3 | Rename built app bundle to `Display Control Center.app`: set `PRODUCT_NAME: "Display Control Center"` under `ScreenControl.settings.base` in `project.yml`, pin it in `AppBundleGuardTests`, and update check bundle paths (`Display Control Center.app`) | 40 | infra+app | done |

### Split requirements

- **REQ-30, REQ-40, REQ-41 (8.1, 8.3):** user-facing strings, `CFBundleDisplayName`, and `PRODUCT_NAME` (`Display Control Center.app`) read `Display Control Center`. Bundle identifier (`com.kaspi.ScreenControl`), helper binary (`ScreenControlWatchdog`), and Swift package target names stay unchanged so the watchdog helper, signing identity, and defaults store stay compatible.
- **REQ-40 (8.2):** exact `Exo 2 Black 900 Italic` glyph outlines (`D`, `C`, `C`) are converted to SVG `<path>` elements via CoreText so the icon renders identically everywhere with zero runtime font dependency. Keeps Apple's `824×824` centered squircle tile (`x=100, y=100, rx=185.4`, ~62% opaque) and zero stray margin pixels.

## Milestone 9 – Spotlight Off-Screen Recovery

| # | Task | REQs | Kind | Status |
|---|------|------|------|--------|
| 9.1 | Spotlight off-screen recovery after disable: `SpotlightRecovery` port in `DisplayPowerApp` called by `DisplayPanelModel.toggle` only after a successful disable; `SpotlightRecoveryController` + injectable `SpotlightSystemDriver` in `DisplayPowerAdapters` (detects floating Spotlight windows owned by `com.apple.campo` / `com.apple.Spotlight` outside all active displays, clears `com.apple.Spotlight` sticky position keys via `CFPreferences`, sends `SIGTERM` to stranded host PIDs only); `SpotlightRecoveryGlue` + `AppComposition` wiring + unit tests & composition guards + manual check | 09, 26 | adapter+app | done |
| 9.2 | Full-bleed retro computer squircle AppIcon (no dark outer boundary, retro Instagram-camera style): make the `824×824` macOS squircle itself the warm cream-beige retro computer casing with top cooling vents, recessed CRT bezel + dark scanlined CRT glass (`640×444`), full-scale (`1.0×`) neon-purple `Exo 2 Black 900 Italic` `DCC` letters, floppy slot, and amber power LED; regenerate `AppIcon.appiconset` PNGs and pin warm beige outer casing + full-scale `DCC` pixels in `AppBundleGuardTests` | 40 | infra+app | done |

### Split requirements

- **REQ-09, REQ-26 (9.1):** recovery runs synchronously once right after `disable(id)` succeeds (zero timers or polling). Only floating windows (`layer > 0`, `width >= 100`, `height >= 20`) owned by `com.apple.campo` (macOS 26/27 `Siri AI`) or `com.apple.Spotlight` (macOS 14–15) are checked against active display bounds. When active display bounds are empty or every floating Spotlight window intersects an active display, nothing is cleared or terminated. Best-effort: `recoverIfOffScreen()` is non-throwing and never alters display power outcome.
- **REQ-40 (9.2):** removes the dark charcoal outer squircle border so the retro beige computer casing itself fills the entire `824×824` macOS squircle edge-to-edge (no stand, no dark frame), enlarging the recessed CRT screen and rendering `DCC` at full `1.0×` scale inside it. The horizontal lockup (`screen-control-logo.svg`) stays unchanged.

