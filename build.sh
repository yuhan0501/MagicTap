#!/bin/bash
# Build MagicTap (SwiftPM release) → build/MagicTap.app → /Applications/MagicTap.app
set -euo pipefail
cd "$(dirname "$0")"

NO_INSTALL=0
for arg in "$@"; do
  case "$arg" in
    --no-install) NO_INSTALL=1 ;;
    *) echo "Usage: $0 [--no-install]" >&2; exit 1 ;;
  esac
done

APP="build/MagicTap.app"
SIGN_ID="${SIGN_ID:--}"

echo "==> Building MagicTap (release)…"
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
BIN="$BIN_DIR/MagicTap"

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/MagicTap"
cp resources/AppIcon.icns "$APP/Contents/Resources/"
cp -R resources/loc/*.lproj "$APP/Contents/Resources/"

cat > "$APP/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>com.yuhan.magictap</string>
  <key>CFBundleName</key><string>MagicTap</string>
  <key>CFBundleDisplayName</key><string>MagicTap</string>
  <key>CFBundleExecutable</key><string>MagicTap</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string></array>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHumanReadableCopyright</key><string>© 2026 yuhan. MIT License.</string>
</dict></plist>
PL

if [ "$SIGN_ID" = "-" ]; then
  codesign -s - -f -i com.yuhan.magictap "$APP"
else
  codesign -s "$SIGN_ID" -f -i com.yuhan.magictap --options runtime --timestamp "$APP"
fi
codesign -dv "$APP" 2>&1 | grep -E "^Identifier|TeamIdentifier|Signature"

if [ "$NO_INSTALL" -eq 0 ]; then
  pkill -x MagicTap || true
  sleep 0.3
  rm -rf /Applications/MagicTap.app
  cp -R "$APP" /Applications/
  echo "installed /Applications/MagicTap.app"
else
  echo "built $APP (skipped install)"
fi
