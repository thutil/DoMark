#!/bin/bash
# Assemble Domark.app from the binary that `swift build` produces.
# It has to run as a real .app to get a proper menu bar, Dock icon and window.
set -euo pipefail
cd "$(dirname "$0")/.."

CONFIG="${1:-release}"
APP="build/Domark.app"

echo "▸ building (${CONFIG})…"
swift build -c "$CONFIG"
BIN="$(swift build -c "$CONFIG" --show-bin-path)/Domark"

echo "▸ assembling ${APP}…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Domark"
cp Bundle/Info.plist "$APP/Contents/Info.plist"
cp Bundle/PrivacyInfo.xcprivacy "$APP/Contents/Resources/PrivacyInfo.xcprivacy"

# Package resources (SwiftMath's fonts). Bundle.module looks for them in Contents/Resources;
# without this an installed copy finds no math fonts and stops the first time it draws a formula.
for bundle in "$(dirname "$BIN")"/*.bundle; do
  [ -d "$bundle" ] && cp -R "$bundle" "$APP/Contents/Resources/"
done

# Icon — generated on demand if missing. Edit its look in Icon/make-icon.swift
[ -f Icon/Domark.icns ] || swift Icon/make-icon.swift
cp Icon/Domark.icns "$APP/Contents/Resources/Domark.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"

# Ad-hoc signature — required on Apple Silicon once the bundle has been modified.
# SANDBOX=1 adds the App Store entitlements, to try the sandboxed app before uploading it.
echo "▸ signing…"
if [ "${SANDBOX:-0}" = 1 ]; then
  codesign --force --sign - --timestamp=none --entitlements Bundle/Domark.entitlements "$APP"
else
  codesign --force --sign - --timestamp=none "$APP"
fi

# Deliberately NOT registered with LaunchServices: build/ is the throwaway test copy.
# Scripts/install.sh registers the one in /Applications so Finder lists it only once.

echo "✅ $(pwd)/$APP"
