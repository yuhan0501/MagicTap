#!/bin/bash
# Build, sign, notarize, staple, package (ZIP + DMG), verify, and checksum MagicTap.
set -euo pipefail
cd "$(dirname "$0")/.."

SKIP_NOTARIZE=0
NOTARY_PROFILE="MagicTap-Notary"
NOTARY_KEYCHAIN="${NOTARY_KEYCHAIN:-}"

while [ $# -gt 0 ]; do
  case "$1" in
    --skip-notarize) SKIP_NOTARIZE=1; shift ;;
    --profile)
      if [ $# -lt 2 ]; then
        echo "Error: --profile requires a keychain profile name" >&2
        exit 1
      fi
      NOTARY_PROFILE="$2"
      shift 2
      ;;
    --keychain)
      if [ $# -lt 2 ]; then
        echo "Error: --keychain requires a keychain file path" >&2
        exit 1
      fi
      NOTARY_KEYCHAIN="$2"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [--skip-notarize] [--profile <keychain-profile>] [--keychain <path>]"
      exit 0
      ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

NOTARY_ARGS=(--keychain-profile "$NOTARY_PROFILE")
if [ -n "$NOTARY_KEYCHAIN" ]; then
  NOTARY_ARGS+=(--keychain "$NOTARY_KEYCHAIN")
fi

VERSION="${VERSION:-$(tr -d '[:space:]' < VERSION)}"
APP="build/MagicTap.app"
DIST="dist"
NOTARIZE_ZIP="$DIST/MagicTap-${VERSION}-notarize.zip"
FINAL_ZIP="$DIST/MagicTap-${VERSION}-universal.zip"
DMG="$DIST/MagicTap-${VERSION}-universal.dmg"

if [ -z "${SIGN_ID:-}" ]; then
  SIGN_ID="$(security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -n 1 || true)"
fi

if [ "$SKIP_NOTARIZE" -eq 0 ] && { [ -z "$SIGN_ID" ] || [ "$SIGN_ID" = "-" ]; }; then
  echo "Error: A valid 'Developer ID Application' identity is required for notarized release." >&2
  echo "       Pass --skip-notarize to build without Apple notarization." >&2
  exit 1
fi

if [ -z "$SIGN_ID" ]; then
  SIGN_ID="-"
fi

echo "==> Running unit tests…"
swift test

echo "==> Building universal release app bundle (VERSION=${VERSION})…"
SIGN_ID="$SIGN_ID" ./build.sh --no-install --universal

rm -rf "$DIST"
mkdir -p "$DIST"

if [ "$SKIP_NOTARIZE" -eq 0 ]; then
  echo "==> Creating archive for app notarization…"
  ditto -c -k --keepParent "$APP" "$NOTARIZE_ZIP"

  echo "==> Submitting MagicTap.app to Apple Notary Service (profile: ${NOTARY_PROFILE})…"
  xcrun notarytool submit "$NOTARIZE_ZIP" "${NOTARY_ARGS[@]}" --wait

  echo "==> Stapling notarization ticket to MagicTap.app…"
  xcrun stapler staple "$APP"
  xcrun stapler validate "$APP"
  rm -f "$NOTARIZE_ZIP"
else
  echo "==> Skipping app notarization (--skip-notarize)."
fi

echo "==> Packaging final ZIP: ${FINAL_ZIP}…"
ditto -c -k --keepParent "$APP" "$FINAL_ZIP"

echo "==> Packaging DMG: ${DMG}…"
STAGING="$(mktemp -d "${TMPDIR:-/tmp}/magictap-dmg.XXXXXX")"
trap 'rm -rf "$STAGING"' EXIT
cp -R "$APP" "$STAGING/MagicTap.app"
ln -s /Applications "$STAGING/Applications"
hdiutil create -volname "MagicTap ${VERSION}" -srcfolder "$STAGING" -ov -format UDZO "$DMG"
rm -rf "$STAGING"
trap - EXIT

if [ "$SIGN_ID" != "-" ]; then
  echo "==> Signing DMG with ${SIGN_ID}…"
  codesign --force --sign "$SIGN_ID" --timestamp "$DMG"
fi

if [ "$SKIP_NOTARIZE" -eq 0 ]; then
  echo "==> Submitting DMG to Apple Notary Service…"
  xcrun notarytool submit "$DMG" "${NOTARY_ARGS[@]}" --wait

  echo "==> Stapling notarization ticket to DMG…"
  xcrun stapler staple "$DMG"
  xcrun stapler validate "$DMG"

  echo "==> Verifying Gatekeeper acceptance…"
  spctl -a -vvv -t exec "$APP"
  spctl -a -vvv -t open --context context:primary-signature "$DMG"
else
  echo "==> Skipping DMG notarization and Gatekeeper check (--skip-notarize)."
fi

echo "==> Generating SHA256SUMS.txt…"
(cd "$DIST" && shasum -a 256 "MagicTap-${VERSION}-universal.dmg" "MagicTap-${VERSION}-universal.zip" > SHA256SUMS.txt)
cat "$DIST/SHA256SUMS.txt"

echo "==> Release artifacts ready in ${DIST}/"
