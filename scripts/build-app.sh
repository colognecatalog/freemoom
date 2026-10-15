#!/bin/bash
# Builds FreeMoom.app, a menu bar agent wrapping the same binary as the CLI.
# The icon is rendered by the binary itself (freemoom _icon), so there are no
# image assets in the repo.
set -euo pipefail

cd "$(dirname "$0")/.."
APP="${1:-/Applications/FreeMoom.app}"
BIN=.build/release/freemoom

echo "building release binary"
swift build -c release

echo "assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/FreeMoom"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>              <string>FreeMoom</string>
  <key>CFBundleDisplayName</key>       <string>FreeMoom</string>
  <key>CFBundleIdentifier</key>        <string>net.smithlabs.freemoom</string>
  <key>CFBundleExecutable</key>        <string>FreeMoom</string>
  <key>CFBundleIconFile</key>          <string>FreeMoom</string>
  <key>CFBundlePackageType</key>       <string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key>           <string>1</string>
  <key>LSMinimumSystemVersion</key>    <string>13.0</string>
  <key>LSUIElement</key>               <true/>
  <key>NSHumanReadableCopyright</key>  <string>FreeMoom, MIT licensed</string>
</dict>
</plist>
PLIST

echo "rendering icon"
ICONSET=$(mktemp -d)/FreeMoom.iconset
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  "$BIN" _icon "$size"            "$ICONSET/icon_${size}x${size}.png"
  "$BIN" _icon "$((size * 2))"    "$ICONSET/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/FreeMoom.icns"

# Ad-hoc signature. Accessibility permission is keyed to the signature, so a
# stable identity keeps macOS from asking again after every rebuild.
echo "signing"
codesign --force --deep --sign - --identifier net.smithlabs.freemoom "$APP"

echo
echo "built $APP"
echo "launch it with: open \"$APP\""
