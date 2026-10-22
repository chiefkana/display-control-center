# A separate watchdog helper restores displays when the app dies

Displays disabled through the private API stay disabled after the app exits, and SIGKILL or a frozen app gives the app no chance to re-enable them. A small background helper, registered via SMAppService, watches the app's process and a 2-second heartbeat; on exit or 10 seconds of silence it enables every display. It never relaunches the app, so quitting the app stays fully in the user's control.

## Considered Options

- In-app quit hook and signal handlers only: cannot cover SIGKILL or hangs. Kept as the first layer.
- launchd KeepAlive restarting the app: rejected, the app should not resist being quit.

## Consequences

- If SMAppService rejects unsigned local builds, fall back to a LaunchAgent plist in ~/Library/LaunchAgents.
- A main thread blocked for over 10 seconds re-enables displays unexpectedly; accepted as harmless.
