#!/bin/bash
# install.sh: install or update FreeMoom from the latest GitHub release.
#
#   curl -fsSL https://raw.githubusercontent.com/colognecatalog/freemoom/main/install.sh | bash
#
# It downloads the release, checks it against SHA256SUMS, and puts
# FreeMoom.app in ~/Applications and the freemoom CLI in ~/.local/bin. If the
# ultrawide hotkeys file isn't there yet, it adds that too. Running it again
# changes nothing unless a new release is out. No sudo, no symlinks.
#
# Settings, all optional:
#   FREEMOOM_VERSION=0.1.0     install this version instead of the latest
#   FREEMOOM_APPDIR=<dir>      where FreeMoom.app goes (default ~/Applications)
#   FREEMOOM_BINDIR=<dir>      where the CLI goes (default ~/.local/bin)
#   FREEMOOM_CONFIGDIR=<dir>   where hotkeys.json goes (default ~/.config/freemoom)
#   FREEMOOM_NO_OPEN=1         don't launch the app at the end

set -euo pipefail

REPO=colognecatalog/freemoom
APPDIR="${FREEMOOM_APPDIR:-$HOME/Applications}"
BINDIR="${FREEMOOM_BINDIR:-$HOME/.local/bin}"
CONFIGDIR="${FREEMOOM_CONFIGDIR:-$HOME/.config/freemoom}"
APP="$APPDIR/FreeMoom.app"

major=$(sw_vers -productVersion | cut -d. -f1)
if [ "$major" -lt 13 ]; then
	echo "FreeMoom needs macOS 13 or later; this Mac has $(sw_vers -productVersion)." >&2
	exit 1
fi

# The latest release, from where /releases/latest redirects. This skips the
# GitHub API, so there's no rate limit and no login.
if [ -n "${FREEMOOM_VERSION:-}" ]; then
	VERSION="${FREEMOOM_VERSION#v}"
else
	url=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest")
	VERSION="${url##*/v}"
fi
case "$VERSION" in
	[0-9]*.[0-9]*.[0-9]*) ;;
	*) echo "Couldn't work out the latest FreeMoom version (got '$VERSION')." >&2; exit 1 ;;
esac
echo "==> FreeMoom $VERSION"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
download() {
	curl -fsSL --retry 3 -o "$TMP/$1" "https://github.com/$REPO/releases/download/v$VERSION/$1" || {
		echo "Couldn't download $1 from the FreeMoom $VERSION release. Nothing was installed." >&2
		exit 1
	}
}
ZIP="FreeMoom-$VERSION.zip"
TARBALL="freemoom-$VERSION-macos-universal.tar.gz"
download SHA256SUMS
download "$ZIP"
download "$TARBALL"
(cd "$TMP" && shasum -a 256 -c SHA256SUMS >/dev/null) || {
	echo "The download doesn't match the release's SHA256SUMS. Nothing was installed." >&2
	exit 1
}
echo "  downloaded and checked against SHA256SUMS"

# The app. Leave a matching version alone: macOS ties the Accessibility
# grant to the build, so replacing it for nothing would make you grant it
# again.
installed=""
if [ -d "$APP" ]; then
	installed=$(defaults read "$APP/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null || true)
fi
UPDATED_APP=""
if [ "$installed" = "$VERSION" ]; then
	echo "  app already at $VERSION: $APP"
else
	if pgrep -qx FreeMoom; then
		osascript -e 'quit app "FreeMoom"' 2>/dev/null || pkill -x FreeMoom || true
		sleep 1
	fi
	ditto -x -k "$TMP/$ZIP" "$TMP/app"
	mkdir -p "$APPDIR"
	rm -rf "$APP"
	ditto "$TMP/app/FreeMoom.app" "$APP"
	if [ -n "$installed" ]; then
		echo "  app updated from $installed: $APP"
		UPDATED_APP=1
	else
		echo "  app installed: $APP"
	fi
fi

# The CLI.
tar -xzf "$TMP/$TARBALL" -C "$TMP" freemoom
if [ -f "$BINDIR/freemoom" ] && cmp -s "$TMP/freemoom" "$BINDIR/freemoom"; then
	echo "  CLI already at $VERSION: $BINDIR/freemoom"
else
	mkdir -p "$BINDIR"
	install -m 755 "$TMP/freemoom" "$BINDIR/freemoom"
	echo "  CLI installed: $BINDIR/freemoom"
fi
case ":$PATH:" in
	*":$BINDIR:"*) ;;
	*) echo "  $BINDIR isn't on your PATH. Add this to ~/.zshrc to run freemoom by name:"
	   echo "    export PATH=\"$BINDIR:\$PATH\"" ;;
esac

# Hotkeys: Ctrl+Cmd+J/K/L for the ultrawide thirds. Never replaces your own.
if [ -e "$CONFIGDIR/hotkeys.json" ]; then
	echo "  hotkeys left as they are: $CONFIGDIR/hotkeys.json"
else
	mkdir -p "$CONFIGDIR"
	curl -fsSL -o "$CONFIGDIR/hotkeys.json" \
		"https://raw.githubusercontent.com/$REPO/v$VERSION/examples/hotkeys-ultrawide.json"
	echo "  hotkeys installed (Ctrl+Cmd+J/K/L): $CONFIGDIR/hotkeys.json"
fi

if [ -z "${FREEMOOM_NO_OPEN:-}" ]; then
	open "$APP"
fi

cat <<EOF

Done. FreeMoom needs Accessibility to move windows: System Settings >
Privacy & Security > Accessibility, turn on FreeMoom, then quit and reopen it
from the menu bar.
EOF
if [ -n "$UPDATED_APP" ]; then
	cat <<EOF
This was an update, so the old Accessibility entry no longer applies even if
it still shows as on. Remove FreeMoom from that list with the minus button and
add it again.
EOF
fi
