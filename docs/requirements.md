# Screen Control – Requirements

Terms in **bold** are defined in [CONTEXT.md](../CONTEXT.md). Decisions behind them live in [docs/adr](./adr).

Platform: Apple Silicon, macOS 14+. Personal use; not released.

## Display Power

**REQ-01 Display list**
The panel lists every physically connected display, Enabled or Disabled, with its name, Main/External tag, resolution, enabled state and brightness slider.
*Accepts when:*
- A **Disabled display** stays listed, dimmed, with its enable button, even though macOS no longer reports it as active.
- Unplugging a display, Enabled or Disabled, removes its row.

**REQ-02 Disable a display**
Any **Enabled display** except the **Last enabled display** can be disabled; it leaves the desktop arrangement.
*Accepts when:* after disabling, the display is listed as Disabled and windows move to the remaining displays.

**REQ-03 Enable a display**
Any **Disabled display** can be enabled again.
*Accepts when:* after enabling, the display is listed as Enabled and is part of the desktop arrangement.

**REQ-04 Last enabled display**
The **Last enabled display** cannot be disabled.
*Accepts when:*
- With one Enabled display, its toggle is locked in the UI.
- A disable request for it is rejected and nothing changes.

**REQ-05 Rescue**
When a disconnect leaves no Enabled display, one display is re-enabled: the **Main display** if present, otherwise the most recently Disabled display.
*Accepts when:*
- Main disabled, Dell enabled, Dell unplugged → Main is enabled.
- Desktop Mac, displays A then B disabled, C enabled, C unplugged → B is enabled.
- Only one display is re-enabled.

**REQ-06 No automatic disabling**
A display is only ever disabled by a button press. Automatic changes only ever enable displays.
*Accepts when:* reconnecting a display, waking from sleep or launching the app never disables a display.

**REQ-07 Sleep and wake**
Sleep and wake keep every display's enabled state.

**REQ-08 Reconnect**
Unplugging a Disabled display forgets its Disabled state. When it is plugged back in, it is Enabled.
*Accepts when:* Dell disabled, unplugged, plugged back in → Dell is Enabled and listed as Enabled.

**REQ-09 Spotlight recentered after disable**
Disabling a display never leaves macOS Spotlight stranded off-screen.
*Accepts when:*
- After a display is disabled, if a floating Spotlight window sits outside every remaining Enabled display, its sticky position keys (`userHasMovedWindow`, `lastWindowPosition`, `lastVisibleScreenRect` in `com.apple.Spotlight`) are cleared and the Spotlight host process is asked to restart so macOS recenters it on an active display.
- If Spotlight's floating windows already intersect an active display, Spotlight and its preferences are left untouched.
- A failure to inspect or restart Spotlight never fails or blocks disabling a display.

## Safety Net

**REQ-10 Restore on quit**
Quitting the app, logging out, shutting down, or SIGTERM/SIGINT/SIGHUP enables every display.

**REQ-11 Restore on crash**
A crash signal (SIGSEGV, SIGBUS, SIGILL, SIGTRAP, SIGABRT) attempts to enable every display before exit. Best effort.

**REQ-12 Restore on launch**
Launching the app enables every display.

**REQ-13 Watchdog on exit**
A background helper enables every display within 1 second of the app exiting for any reason, including SIGKILL.

**REQ-14 Watchdog on freeze**
The helper enables every display when the app sends no heartbeat for 10 seconds. The app sends one every 2 seconds.

**REQ-15 Watchdog never relaunches**
The helper never starts the app.

**REQ-16 Watchdog recovery**
If the helper is killed, it is restarted. On start it enables every display if the app is not running, otherwise it resumes watching.

**REQ-17 Restart**
After a Mac restart every display is enabled.

## Brightness

**REQ-20 Main display brightness**
The Main display's slider sets its **Hardware brightness**.

**REQ-21 External display brightness**
An External display's slider sets its **Hardware brightness** over DDC when the display supports it.
*Accepts when:* dragging sends at most one command per 50 ms and always sends the final value.

**REQ-22 Software dimming fallback**
An External display without controllable Hardware brightness gets **Software dimming**, marked as such in the UI. A Main display whose Hardware brightness cannot be controlled also falls back to Software dimming.

**REQ-23 Software dimming floor**
**Software dimming** never goes below 10%.

**REQ-24 Software dimming memory**
The **Software dimming** level is remembered per display.
*Accepts when:* it is reapplied after enable, sleep/wake and any display reconfiguration.

**REQ-25 Disabled display slider**
A Disabled display's slider is shown greyed out and cannot be changed.

**REQ-26 Idle cost**
When idle, the app does no polling and uses near 0% CPU.

**REQ-27 Brightness released on quit**
The app leaves no brightness change behind while it is not running.
*Accepts when:*
- Quitting returns every display the app changed to the brightness it had when the app took it over, the Main display included.
- Relaunching the app brings back the level the app last set, on a display that still holds the level the app left it at.
- A display whose brightness was changed while the app was not running keeps that level: the app adopts it and never puts its own level back over it.

## Brightness Keys

**REQ-30 Key takeover**
The brightness keys control the Enabled display under the cursor. The app asks for Accessibility permission to do this.

**REQ-31 Key steps**
Each press moves brightness by 1/32. With Option+Shift, by 1/128.

**REQ-32 Brightness indicator**
Each key press shows an on-screen indicator on the affected display with the new level.

**REQ-33 Disabled displays are skipped**
The brightness keys never change a Disabled display.

## App Shell

**REQ-40 Menu bar app**
The app lives in the menu bar with no Dock icon.
*Accepts when:*
- Clicking the menu bar item opens the panel.
- The panel's "Open Window" button shows the same view in a window.

**REQ-41 Launch at login**
The panel has a launch-at-login toggle, off by default.

## Out of Scope

- True Tone toggle
- Apple Studio Display / Pro Display hardware brightness
- Automatic brightness modes
- Intel Macs, macOS before 14
- Release: signing, notarization, licence, updates
