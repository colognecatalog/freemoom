# Changelog

All notable changes to FreeMoom are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- `install.sh`, a one-line install and update from the latest release that
  checks the download against `SHA256SUMS`. The repo is public, so it and the
  manual steps need no GitHub login.

## [0.1.0] - 2026-11-27

First packaged release.

### Added

- CLI for halves, quarters, thirds, two-thirds, arbitrary grid cells, maximize,
  center, grow, shrink, nudge, send to the next display, and revert.
- Menu bar app (the same binary launched from `FreeMoom.app`) with the three
  third snaps, maximize, center, revert, an Edit Hotkeys item, and an Open at
  Login toggle.
- Global hotkeys from `~/.config/freemoom/hotkeys.json`, through Carbon's
  `RegisterEventHotKey`, so no extra permission beyond Accessibility.
- `freemoom version` and `--version`.
- Universal binary (arm64 and x86_64) for macOS 13 and later.
- GitHub Release with the zipped app, the CLI tarball, and SHA-256 checksums.

[Unreleased]: https://github.com/colognecatalog/freemoom/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/colognecatalog/freemoom/releases/tag/v0.1.0
