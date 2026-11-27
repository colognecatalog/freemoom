# Hotkeys

FreeMoom reads `~/.config/freemoom/hotkeys.json` when the app or the daemon
starts. After editing it, quit and reopen FreeMoom.

## Format

A JSON array of bindings:

```json
[
  { "key": "j", "mods": ["ctrl", "cmd"], "command": ["third-left", "--gap", "1"] }
]
```

| Field     | Values                                                                 |
|-----------|------------------------------------------------------------------------|
| `key`     | `a` to `z`, `0` to `9`, `left`, `right`, `up`, `down`, `space`, `return`, `escape`, `tab`, `pad0` to `pad9` |
| `mods`    | any of `ctrl`, `alt`, `shift`, `cmd` (`control`, `opt`, `option`, `command` also work) |
| `command` | any CLI command and its arguments, see [usage](usage.md)               |

## Defaults

If the file does not exist, FreeMoom writes these on first run:

| Hotkey           | Command        |
|------------------|----------------|
| Ctrl+Alt+Left    | `left`         |
| Ctrl+Alt+Right   | `right`        |
| Ctrl+Alt+Up      | `max`          |
| Ctrl+Alt+Down    | `center 0.8`   |
| Ctrl+Alt+Pad7    | `tl`           |
| Ctrl+Alt+Pad9    | `tr`           |
| Ctrl+Alt+Pad1    | `bl`           |
| Ctrl+Alt+Pad3    | `br`           |
| Ctrl+Alt+N       | `display next` |
| Ctrl+Alt+Z       | `revert`       |

## Ultrawide thirds

[`examples/hotkeys-ultrawide.json`](../examples/hotkeys-ultrawide.json) is the
three-key setup FreeMoom was built for: Ctrl+Cmd+J, K and L snap to the left,
middle and right third with a 1 point gap. [Install](install.md#from-a-release)
shows how to fetch it.

## Conflicts

FreeMoom claims keys with Carbon's `RegisterEventHotKey`. If another app already
owns a combination, that binding is skipped and the log says so. If another
window manager registers the same keys after FreeMoom does, both fire. Quit the
other one.
