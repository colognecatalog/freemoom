# Install

FreeMoom needs macOS 13 or later. The release binary is universal, so it runs
natively on Apple silicon and Intel.

## With the install script

```sh
curl -fsSL https://raw.githubusercontent.com/colognecatalog/freemoom/main/install.sh | bash
```

It downloads the latest release, checks it against `SHA256SUMS`, and installs:

- `FreeMoom.app` in `~/Applications`. A copy that's already at that version
  is left alone, so the Accessibility grant survives a rerun.
- The `freemoom` CLI in `~/.local/bin`. It tells you if that isn't on your
  PATH.
- The ultrawide hotkeys in `~/.config/freemoom/hotkeys.json`, only if you
  don't have that file yet.

Then it opens the app. Grant Accessibility as in step 3 below. To update, run
it again. Settings for other folders or a pinned version are at the top of
[install.sh](../install.sh). It needs no login, `sudo` or Homebrew.

## From a release by hand

1. Download the app and unpack it into `~/Applications`:

   ```sh
   mkdir -p /tmp/freemoom ~/Applications
   curl -fsSL -o /tmp/freemoom/FreeMoom.zip https://github.com/colognecatalog/freemoom/releases/latest/download/FreeMoom-0.1.0.zip
   ditto -x -k /tmp/freemoom/FreeMoom.zip ~/Applications
   ```

   Change `0.1.0` to the version on the
   [latest release](https://github.com/colognecatalog/freemoom/releases/latest).

2. Launch it:

   ```sh
   open ~/Applications/FreeMoom.app
   ```

   An **FM** mark appears in the menu bar. There is no Dock icon.

3. Grant Accessibility in System Settings > Privacy & Security > Accessibility.
   Until you do, the menu's first item reads "Accessibility permission needed"
   and opens that pane. Quit and reopen FreeMoom afterwards so the menu drops
   the warning.

4. Optional: turn on Open at Login from the menu.

5. Optional: restore the ultrawide thirds hotkeys (Ctrl+Cmd+J/K/L), then quit
   and reopen FreeMoom, since hotkeys are read at launch:

   ```sh
   mkdir -p ~/.config/freemoom
   curl -fsSL -o ~/.config/freemoom/hotkeys.json \
     https://raw.githubusercontent.com/colognecatalog/freemoom/main/examples/hotkeys-ultrawide.json
   ```

### Verify the download

```sh
cd /tmp/freemoom
curl -fsSLO https://github.com/colognecatalog/freemoom/releases/latest/download/SHA256SUMS
mv FreeMoom.zip FreeMoom-0.1.0.zip
shasum -a 256 -c SHA256SUMS --ignore-missing
```

### Downloaded with a browser instead

Browsers mark downloads as quarantined, and Gatekeeper refuses an ad-hoc signed
app with a "cannot be opened" or "is damaged" message. Clear the flag after
unpacking:

```sh
xattr -dr com.apple.quarantine ~/Applications/FreeMoom.app
```

Files fetched with `gh` or `curl` do not get the quarantine flag.

## The CLI on its own

```sh
mkdir -p /tmp/freemoom ~/.local/bin
curl -fsSL -o /tmp/freemoom/freemoom.tar.gz https://github.com/colognecatalog/freemoom/releases/latest/download/freemoom-0.1.0-macos-universal.tar.gz
tar -xzf /tmp/freemoom/freemoom.tar.gz -C ~/.local/bin
freemoom --version
```

When you run the CLI from a terminal, macOS checks the terminal app's
Accessibility permission (Ghostty, iTerm, Terminal), not `freemoom`'s.

## From source

Needs the Command Line Tools (`xcode-select --install`). A full Xcode install is
not required.

```sh
git clone https://github.com/colognecatalog/freemoom.git
cd freemoom
./scripts/build-app.sh ~/Applications/FreeMoom.app
cp .build/universal/freemoom ~/.local/bin/
```

## Updating

Run the install script again, or quit FreeMoom and repeat the download steps. The app is signed ad hoc because
there is no Developer ID, and macOS ties the Accessibility grant to the
signature, so every new build loses it. The old toggle stays on in System
Settings but no longer applies: remove FreeMoom from the list with the minus
button and add it again.

## Uninstall

1. Turn off Open at Login in the FreeMoom menu, then quit it.
2. Remove FreeMoom from System Settings > Privacy & Security > Accessibility.
3. Delete the files:

   ```sh
   rm -rf ~/Applications/FreeMoom.app ~/.local/bin/freemoom
   rm -rf ~/.config/freemoom "$HOME/Library/Application Support/FreeMoom" ~/Library/Logs/FreeMoom.log
   ```
