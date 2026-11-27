# How it works

FreeMoom is about 900 lines of Swift with no dependencies beyond AppKit,
ApplicationServices and Carbon.

| File              | Role                                                          |
|-------------------|---------------------------------------------------------------|
| `main.swift`      | CLI parsing and dispatch; picks CLI or menu bar mode at launch |
| `AXWindow.swift`  | focused window lookup and frame changes through Accessibility |
| `Geometry.swift`  | grid math and the coordinate conversions                      |
| `Hotkeys.swift`   | hotkey config and Carbon registration                         |
| `MenuBar.swift`   | status item, menu, Open at Login, and the drawn icon          |
| `Undo.swift`      | the remembered frame per window, for `revert`                 |
| `Log.swift`       | the menu bar app's log file                                   |
| `Version.swift`   | the release version                                           |

## One binary, two modes

Launched from inside `FreeMoom.app` with no arguments, the binary starts the menu
bar app. Run anywhere else, or with arguments, it is the CLI. The menu items and
hotkeys call the same `Commands.run` the CLI uses.

## Coordinate spaces

Mixing up the two coordinate spaces is the classic bug in this kind of tool:

```
AppKit (NSScreen)      origin bottom-left of the primary display, y grows up
Accessibility (AX)     origin top-left of the primary display, y grows down
```

`Space.toAX` and `Space.toAppKit` in `Geometry.swift` are the only places the
conversion happens.

## Setting a frame

Windows snap to `visibleFrame`, which is the display minus the menu bar and the
Dock. Setting a frame runs size, then position, then size again: many apps clamp
a requested size against the display the window is on, so a move to another
display fails without the second size call.

## Undo keys

Undo entries are keyed by the window number from `CGWindowListCopyWindowInfo`
rather than the window title, because plenty of apps rewrite their title
constantly. Window numbers and bounds are readable without Screen Recording
permission; only titles need it.

## Hotkeys without extra permission

Carbon's `RegisterEventHotKey` is old API, but it is still the documented way to
claim a system-wide key combination, and unlike a `CGEvent` tap it needs no
Input Monitoring permission.

## Icon

The menu bar mark and the app icon are drawn in code (`Icon` in
`MenuBar.swift`). `scripts/build-app.sh` calls the hidden `freemoom _icon SIDE
PATH` command to render the `.icns` sizes, so the repo has no image assets.
