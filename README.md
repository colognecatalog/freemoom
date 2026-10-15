# FreeMoom

A small, free window manager for macOS. One binary that works as a CLI and as a
menu bar app.

Built because three keyboard shortcuts were the only part of a commercial window
manager that actually got used: snap the focused window to the left, middle, or
right third of an ultrawide display.

FreeMoom is an independent implementation. It moves windows through Apple's
documented Accessibility API, with no private framework calls.

## Install

```sh
swift build -c release                      # CLI only
cp .build/release/freemoom ~/.local/bin/

./scripts/build-app.sh ~/Applications/FreeMoom.app   # menu bar app
open ~/Applications/FreeMoom.app
```

Grant Accessibility permission in System Settings > Privacy & Security >
Accessibility. Two things to know about that:

- When running the CLI from a terminal, the permission belongs to the terminal
  application, not to `freemoom`.
- The app is signed ad hoc, because there is no Developer ID on this machine.
  macOS keys the Accessibility grant to the signature, so **every rebuild of the
  app invalidates it**. After a rebuild, remove FreeMoom from the Accessibility
  list and add it again.

## Menu bar app

Shows an **FM** mark in the menu bar. The menu carries the three snaps with
their hotkeys, maximize, center, revert, an editor shortcut for the hotkey
config, and an Open at Login toggle (off by default).

Logs to `~/Library/Logs/FreeMoom.log`. Tail it when a hotkey does not fire:

```sh
tail -f ~/Library/Logs/FreeMoom.log
```

## Hotkeys

`~/.config/freemoom/hotkeys.json`, created with defaults on first run.

```json
[
  { "key": "j", "mods": ["ctrl", "cmd"], "command": ["third-left",  "--gap", "1"] },
  { "key": "k", "mods": ["ctrl", "cmd"], "command": ["third-mid",   "--gap", "1"] },
  { "key": "l", "mods": ["ctrl", "cmd"], "command": ["third-right", "--gap", "1"] }
]
```

`command` is any CLI command with its arguments. Modifiers are `ctrl`, `alt`,
`shift`, `cmd`. Keys are letters, digits, arrows, `space`, `return`, `escape`,
`tab`, and `pad0` through `pad9`.

If another window manager is running and owns the same combination, both will
fire. Quit the other one.

## CLI

```
freemoom left | right | top | bottom
freemoom tl | tr | bl | br
freemoom third-left | third-mid | third-right
freemoom two-thirds-left | two-thirds-right
freemoom grid COLS ROWS COL ROW [SPANC SPANR]
freemoom max | center [RATIO]
freemoom grow [N] | shrink [N]
freemoom move left|right|up|down [N]
freemoom display next|prev
freemoom revert
freemoom info
freemoom daemon
```

Options: `--gap N` between tiles, `--margin N` around the screen edge.

`revert` toggles, so pressing it twice returns to where you were.

## How it works

Two coordinate spaces, and mixing them up is the classic bug in this kind of
tool:

```
AppKit (NSScreen)      origin bottom-left of the primary display, y grows up
Accessibility (AX)     origin top-left  of the primary display, y grows down
```

`Space.toAX` and `Space.toAppKit` in `Geometry.swift` are the only places that
conversion happens.

Windows snap to `visibleFrame`, the display minus the menu bar and the Dock, not
to the full frame. Setting a window frame runs size, then position, then size
again: many apps clamp a requested size against the display the window is
currently on, so a cross-display move fails without the second size call.

Undo entries are keyed by the window number from `CGWindowListCopyWindowInfo`
rather than the window title, because plenty of apps rewrite their title
constantly. Window numbers and bounds are readable without Screen Recording
permission; only titles require it.

## Status

Verified on a single built-in display. The three-way ultrawide split still needs
a real test on a 5120x1440 panel.

MIT licensed.
