#!/bin/bash
# Build build/Domark.pkg for the Mac App Store: sandboxed, signed with Apple Distribution,
# provisioning profile embedded, wrapped in an installer package signed for upload.
#
# Usage: ./Scripts/appstore.sh
#
# Needs, once (see README → "Mac App Store"):
#   • "Apple Distribution" and "Mac Installer Distribution" certificates in the keychain
#   • a Mac App Store provisioning profile for com.thutil.domark saved as
#     Bundle/Domark_AppStore.provisionprofile (or point PROVISION_PROFILE at it)
#
# Every upload needs a higher build number. It defaults to the current date and time;
# override with BUILD_NUMBER=…. Upload the .pkg with the Transporter app, or set
# ASC_KEY_ID and ASC_ISSUER (App Store Connect API key in ~/.appstoreconnect/private_keys)
# to upload from here.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Domark.app"
PKG="build/Domark.pkg"
PROVISION="${PROVISION_PROFILE:-Bundle/Domark_AppStore.provisionprofile}"
APP_IDENTITY="${APP_IDENTITY:-Apple Distribution}"
PKG_IDENTITY="${PKG_IDENTITY:-3rd Party Mac Developer Installer}"
BUILD="${BUILD_NUMBER:-$(date +%Y%m%d%H%M)}"

if [ ! -f "$PROVISION" ]; then
  echo "❌ no provisioning profile at $PROVISION"
  echo "   developer.apple.com → Profiles → + → Mac App Store Connect → com.thutil.domark"
  exit 1
fi
# "Mac Installer Distribution" certificates still carry their old name in the keychain
security find-identity -v | grep -q "$PKG_IDENTITY" \
  || PKG_IDENTITY="Mac Installer Distribution"
for id in "$APP_IDENTITY" "$PKG_IDENTITY"; do
  if ! security find-identity -v | grep -q "$id"; then
    echo "❌ no \"$id\" certificate in the keychain"
    echo "   Xcode → Settings → Accounts → Manage Certificates → + → $id"
    exit 1
  fi
done

./Scripts/bundle.sh release

/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD" "$APP/Contents/Info.plist"
cp "$PROVISION" "$APP/Contents/embedded.provisionprofile"

# The App Store wants the app ID and team from the profile in the signature as well
PROFILE_PLIST="$(mktemp)"; ENTITLEMENTS="$(mktemp)"
trap 'rm -f "$PROFILE_PLIST" "$ENTITLEMENTS"' EXIT
security cms -D -i "$PROVISION" > "$PROFILE_PLIST"
APP_ID="$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.application-identifier' "$PROFILE_PLIST")"
TEAM_ID="$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.developer.team-identifier' "$PROFILE_PLIST")"
case "$APP_ID" in
  *.com.thutil.domark) ;;
  *) echo "❌ profile is for $APP_ID, not com.thutil.domark"; exit 1 ;;
esac
cp Bundle/Domark.entitlements "$ENTITLEMENTS"
/usr/libexec/PlistBuddy -c "Add :com.apple.application-identifier string $APP_ID" "$ENTITLEMENTS"
/usr/libexec/PlistBuddy -c "Add :com.apple.developer.team-identifier string $TEAM_ID" "$ENTITLEMENTS"

echo "▸ signing with $APP_IDENTITY (team $TEAM_ID, build $BUILD)…"
codesign --force --timestamp --options runtime \
  --entitlements "$ENTITLEMENTS" --sign "$APP_IDENTITY" "$APP"
codesign --verify --strict --verbose=2 "$APP"

echo "▸ packaging ${PKG}…"
rm -f "$PKG"
productbuild --component "$APP" /Applications --sign "$PKG_IDENTITY" "$PKG"

if [ -n "${ASC_KEY_ID:-}" ] && [ -n "${ASC_ISSUER:-}" ]; then
  echo "▸ validating…"
  xcrun altool --validate-app -f "$PKG" -t macos --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER"
  echo "▸ uploading…"
  xcrun altool --upload-app -f "$PKG" -t macos --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER"
  echo "✅ uploaded build $BUILD — it shows up in App Store Connect → TestFlight once processed"
else
  echo "✅ $(pwd)/$PKG (build $BUILD)"
  echo "   Upload it with the Transporter app, or set ASC_KEY_ID and ASC_ISSUER and run again."
fi
