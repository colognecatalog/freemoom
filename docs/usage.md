# Usage

Every command acts on the focused window. `freemoom --help` prints the same
reference.

## Commands

```
freemoom left | right | top | bottom      half of the usable screen
freemoom tl | tr | bl | br                a quarter
freemoom third-left | third-mid | third-right
freemoom two-thirds-left | two-thirds-right
freemoom grid COLS ROWS COL ROW [SPANC SPANR]
freemoom max                              fill the usable screen
freemoom center [RATIO]                   center at a fraction of the screen, default 0.8
freemoom grow [N] | shrink [N]            resize around the center, default 40 points
freemoom move left|right|up|down [N]      nudge, default 40 points
freemoom display next|prev                send to another display, keeping proportions
freemoom revert                           restore the frame from before the last move
freemoom info                             report the focused window and its display
freemoom daemon                           register the hotkeys and stay running
freemoom hotkeys                          print the hotkey config path
freemoom version                          print the version
```

`grid` cells are zero-indexed from the top left. `freemoom grid 3 2 1 0 2 1`
takes a 3x2 grid and fills two columns of the top row, starting at the second
column.

`revert` toggles, so running it twice puts the window back where it was. FreeMoom
keeps one remembered frame per window for a day, in
`~/Library/Application Support/FreeMoom/undo.json`.

## Options

| Option       | Effect                                     | Default |
|--------------|--------------------------------------------|---------|
| `--gap N`    | gap between tiled windows, in points       | 0       |
| `--margin N` | gap around the edge of the screen          | 0       |

Options can go anywhere on the command line.

## Windows that refuse

Some windows will not resize, such as Xcode simulators and certain Electron
dialogs, and some apps enforce a minimum size. FreeMoom prints a message to
stderr in those cases instead of failing silently.

## Menu bar app

Launching `FreeMoom.app` with no arguments starts the menu bar app. The same
binary with arguments behaves as the CLI.

The menu has:

- Snap Left, Snap Middle, Snap Right (the thirds, with a 1 point gap), each
  labelled with its hotkey when one is bound
- Maximize, Center, Revert
- Edit Hotkeys..., which opens `~/.config/freemoom/hotkeys.json`
- Open at Login, off by default
- Quit FreeMoom

The app logs to `~/Library/Logs/FreeMoom.log`. Tail it when a hotkey does not
fire:

```sh
tail -f ~/Library/Logs/FreeMoom.log
```

## Headless daemon

`freemoom daemon` binds the same hotkeys without a menu bar icon and prints each
binding. Run it from a terminal that has Accessibility permission. Run either the
daemon or the app, not both, since only one process can own a key combination.
