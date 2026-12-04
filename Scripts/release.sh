#!/bin/bash
# Build a Domark.dmg that anyone can download and open: signed with Developer ID,
# hardened runtime, notarized by Apple and stapled, so Gatekeeper shows no warning.
#
# Usage: ./Scripts/release.sh
#
# Notarizing needs a notarytool keychain profile. Create it once (asks for an
# app-specific password from appleid.apple.com):
#   xcrun notarytool store-credentials domark-notary --apple-id <you> --team-id 386XVK3RJ8
# Use another profile name with NOTARY_PROFILE=name. Without a profile the script
# stops after signing and leaves an un-notarized dmg.
set -euo pipefail
cd "$(dirname "$0")/.."

IDENTITY="${SIGN_IDENTITY:-Developer ID Application: Jirapan Yankhan (386XVK3RJ8)}"
PROFILE="${NOTARY_PROFILE:-domark-notary}"
APP="build/Domark.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Bundle/Info.plist)"
DMG="build/Domark-${VERSION}.dmg"

./Scripts/bundle.sh release

# Replace bundle.sh's ad-hoc signature. --options runtime (hardened runtime) and a
# secure timestamp are both required for notarization.
echo "▸ signing with ${IDENTITY}…"
codesign --force --options runtime --timestamp --sign "$IDENTITY" "$APP"
codesign --verify --strict --verbose=2 "$APP"

echo "▸ making ${DMG}…"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"   # drag-to-install target
rm -f "$DMG"
hdiutil create -quiet -volname "Domark" -srcfolder "$STAGE" -fs HFS+ -format UDZO "$DMG"
codesign --force --timestamp --sign "$IDENTITY" "$DMG"

if ! xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1; then
  echo
  echo "⚠️  signed but NOT notarized — no keychain profile \"$PROFILE\"."
  echo "   Create it once, then run this script again:"
  echo "   xcrun notarytool store-credentials $PROFILE --apple-id <your Apple ID> --team-id 386XVK3RJ8"
  echo
  echo "   $(pwd)/$DMG"
  exit 1
fi

echo "▸ notarizing (usually a few minutes)…"
xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait

echo "▸ stapling…"
xcrun stapler staple "$DMG"
spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"

echo "✅ $(pwd)/$DMG"
