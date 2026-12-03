# FreeMoom

[![ci](https://github.com/colognecatalog/freemoom/actions/workflows/ci.yml/badge.svg)](https://github.com/colognecatalog/freemoom/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/colognecatalog/freemoom)](https://github.com/colognecatalog/freemoom/releases/latest)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-informational)
[![license](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

A small, free window manager for macOS. One binary works as a CLI and as a menu
bar app.

FreeMoom exists because three keyboard shortcuts were the only part of a
commercial window manager that ever got used: snap the focused window to the
left, middle or right third of an ultrawide display. It moves windows through
Apple's documented Accessibility API, with no private framework calls.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/colognecatalog/freemoom/main/install.sh | bash
```

That puts the app in `~/Applications`, the CLI in `~/.local/bin` and the
ultrawide hotkeys in `~/.config/freemoom`, after checking the download against
the release's checksums. Run it again to update. Then grant Accessibility in
System Settings > Privacy & Security > Accessibility.
[docs/install.md](docs/install.md) covers manual installs, browser downloads,
building from source, updating and uninstalling.

## Use it

```sh
freemoom third-left --gap 1      # left third of the screen
freemoom grid 3 2 1 0 2 1        # middle and right columns of the top row
freemoom display next            # move to the next display
freemoom revert                  # undo the last move
```

The menu bar app binds global hotkeys from `~/.config/freemoom/hotkeys.json`.

## Documentation

| Doc                                      | Covers                                              |
|------------------------------------------|-----------------------------------------------------|
| [Install](docs/install.md)               | releases, the CLI, source builds, updates, removal  |
| [Usage](docs/usage.md)                   | every command and option, the menu bar app, logs    |
| [Hotkeys](docs/hotkeys.md)               | config format, defaults, the ultrawide example      |
| [How it works](docs/how-it-works.md)     | code layout, coordinate spaces, undo keys, the icon |
| [Building and releasing](docs/releasing.md) | the build script, CI, cutting a release          |

## Status

Verified on a single built-in display. The three-way ultrawide split still needs
a real test on a 5120x1440 panel. Changes are listed in
[CHANGELOG.md](CHANGELOG.md).

## License

MIT. See [LICENSE](LICENSE).
