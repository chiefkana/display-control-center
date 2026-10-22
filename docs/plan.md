# Screen Control – Plan

Each task runs the workflow in CLAUDE.md. Status: `todo` · `doing` · `done`.
Milestones 2–4 are refined into tasks when they start.

## Milestone 1 – Display Power end to end

| # | Task | REQs | Kind | Status |
|---|------|------|------|--------|
| 1.1 | Scaffold Swift package: `DisplayKernel`, `DisplayPower`, test target, strict concurrency | – | infra | done |
| 1.2 | Domain: display list — connected displays, Disabled displays kept listed, unplug forgets Disabled state | 01, 08 | domain | todo |
| 1.3 | Use case: toggle display with the Last enabled display rule | 02, 03, 04, 06 | domain | todo |
| 1.4 | Use case: handle displays changed, including the Rescue | 05, 06, 08 | domain | todo |
| 1.5 | Use case: restore all displays (launch and quit) | 10, 12 | domain | todo |
| 1.6 | Adapter: display catalog — CoreGraphics list, names, resolution, change events, IOKit physical connection | 01, 08, 26 | adapter | todo |
| 1.7 | Adapter: SkyLight power switch | 02, 03, 07, 08 | adapter | todo |
| 1.8 | App shell (XcodeGen project.yml): menu bar panel, display rows, toggles, Open Window, quit/signal hooks, composition root | 01, 04, 10, 12, 40 | app | todo |

## Milestone 2 – Safety Net

Watchdog helper over XPC, crash signals, launch at login. REQs 11, 13, 14, 15, 16, 17, 41.

## Milestone 3 – Brightness

Hardware brightness (Main, DDC), Software dimming, memory, idle cost. REQs 20–26.

## Milestone 4 – Brightness Keys

Key takeover, steps, indicator, Disabled skip. REQs 30–33.
