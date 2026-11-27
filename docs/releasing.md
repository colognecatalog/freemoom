# Building and releasing

## Build

```sh
./scripts/build-app.sh ~/Applications/FreeMoom.app
```

The script builds an arm64 and an x86_64 release binary, joins them with `lipo`
into `.build/universal/freemoom`, assembles the app bundle, renders the icon,
and signs the bundle ad hoc. It reads the version from
`Sources/freemoom/Version.swift`.

For a quick single-arch CLI build while working on the code:

```sh
swift build
.build/debug/freemoom info
```

CI (`.github/workflows/ci.yml`) runs the full app build on every pull request
and every push to `main`.

## Cut a release

1. Set the new version in `Sources/freemoom/Version.swift`.
2. Move the `Unreleased` entries in `CHANGELOG.md` under a new version heading
   with today's date, and update the compare links at the bottom.
3. Merge that to `main` through a pull request.
4. Tag `main` and push the tag:

   ```sh
   git switch main && git pull
   git tag -a v0.2.0 -m "FreeMoom 0.2.0"
   git push origin v0.2.0
   ```

The release workflow (`.github/workflows/release.yml`) then:

- fails if the tag does not match `Version.swift`
- builds the universal app
- uploads `FreeMoom-<version>.zip`, `freemoom-<version>-macos-universal.tar.gz`
  and `SHA256SUMS` to a GitHub Release
- uses the changelog section for that version as the release notes

## Signing

Builds are signed ad hoc. That is enough to run on your own Macs, but each build
needs the Accessibility permission granted again, and browser downloads need the
quarantine flag cleared (see [install](install.md)). A Developer ID certificate
and notarization would fix both.

## CI minutes

The repo is private, and GitHub bills macOS runner minutes at 10 times the Linux
rate against the account's included minutes. One build takes a few minutes.
