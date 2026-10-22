# Screen Control

A personal menu bar app for turning connected displays off and on and adjusting their brightness.

## Displays

**Main display**:
The Mac's built-in panel. Desktop Macs have none.
_Avoid_: Built-in display, internal display, primary display (macOS uses "main display" for the menu-bar screen; that is not this)

**External display**:
Any display connected to the Mac other than the Main display.
_Avoid_: Secondary display, monitor

**Disabled display**:
A connected display that has been turned off by the user and removed from the desktop arrangement.
_Avoid_: Off, hidden, sleeping display

**Enabled display**:
A connected display that is part of the desktop arrangement.

## Rules

**Last enabled display**:
The only remaining Enabled display; it can never be disabled.

**Rescue**:
Automatic re-enabling of one display when a disconnect leaves no Enabled display: the Main display if there is one, otherwise the most recently Disabled display.
_Avoid_: Fallback, auto-restore

## Brightness

**Hardware brightness**:
Brightness set on the display's own backlight.

**Software dimming**:
Darkening a display's image when its Hardware brightness can't be controlled. Remembered per display by the app.
_Avoid_: Fake brightness, gamma brightness
