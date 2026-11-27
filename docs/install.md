# Install

FreeMoom needs macOS 13 or later. The release binary is universal, so it runs
natively on Apple silicon and Intel.

## From a release

The repo is private, so downloads go through the GitHub CLI signed in as
`colognecatalog`. On a fresh Mac, install it first (`brew install gh`) and run
`gh auth login`.

1. Download the app and unpack it into `~/Applications`:

   ```sh
   gh release download -R colognecatalog/freemoom --pattern 'FreeMoom-*.zip' --dir /tmp/freemoom --clobber
   mkdir -p ~/Applications
   ditto -x -k /tmp/freemoom/FreeMoom-*.zip ~/Applications
   ```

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
   gh api -H 'Accept: application/vnd.github.raw' \
     repos/colognecatalog/freemoom/contents/examples/hotkeys-ultrawide.json \
     > ~/.config/freemoom/hotkeys.json
   ```

### Verify the download

```sh
cd /tmp/freemoom
gh release download -R colognecatalog/freemoom --pattern SHA256SUMS --clobber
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
gh release download -R colognecatalog/freemoom --pattern 'freemoom-*-macos-universal.tar.gz' --dir /tmp/freemoom --clobber
mkdir -p ~/.local/bin
tar -xzf /tmp/freemoom/freemoom-*-macos-universal.tar.gz -C ~/.local/bin
freemoom --version
```

When you run the CLI from a terminal, macOS checks the terminal app's
Accessibility permission (Ghostty, iTerm, Terminal), not `freemoom`'s.

## From source

Needs the Command Line Tools (`xcode-select --install`). A full Xcode install is
not required.

```sh
gh repo clone colognecatalog/freemoom
cd freemoom
./scripts/build-app.sh ~/Applications/FreeMoom.app
cp .build/universal/freemoom ~/.local/bin/
```

## Updating

Quit FreeMoom and repeat the download steps. The app is signed ad hoc because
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
