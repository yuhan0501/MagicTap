#!/bin/bash
# Build MagicTap (SwiftPM release) -> build/MagicTap.app -> /Applications/MagicTap.app
set -euo pipefail
cd "$(dirname "$0")"

NO_INSTALL=0
UNIVERSAL=0
ADHOC=0
for arg in "$@"; do
  case "$arg" in
    --no-install) NO_INSTALL=1 ;;
    --universal) UNIVERSAL=1 ;;
    --adhoc) ADHOC=1 ;;
    -h|--help)
      echo "Usage: $0 [--no-install] [--universal] [--adhoc]"
      exit 0
      ;;
    *) echo "Usage: $0 [--no-install] [--universal] [--adhoc]" >&2; exit 1 ;;
  esac
done

BUNDLE_ID="vip.himenu.magictap"
APP="build/MagicTap.app"

if [ -z "${VERSION:-}" ]; then
  if [ -f VERSION ]; then
    VERSION="$(tr -d '[:space:]' < VERSION)"
  else
    VERSION="1.0.0"
  fi
fi
BUILD_NUMBER="${BUILD_NUMBER:-1}"

if [ "$ADHOC" -eq 1 ]; then
  SIGN_ID="-"
elif [ -z "${SIGN_ID:-}" ]; then
  DETECTED_ID="$(security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -n 1 || true)"
  if [ -n "$DETECTED_ID" ]; then
    SIGN_ID="$DETECTED_ID"
    echo "==> Auto-detected signing identity: $SIGN_ID"
  else
    SIGN_ID="-"
    echo "==> WARNING: No Developer ID Application identity found; falling back to ad-hoc signing." >&2
  fi
fi

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

if [ "$UNIVERSAL" -eq 1 ]; then
  echo "==> Building MagicTap $VERSION ($BUILD_NUMBER) [universal: arm64 + x86_64]…"
  swift build -c release --triple arm64-apple-macosx13.0 --scratch-path .build/arm64
  swift build -c release --triple x86_64-apple-macosx13.0 --scratch-path .build/x86_64
  ARM64_BIN="$(swift build -c release --triple arm64-apple-macosx13.0 --scratch-path .build/arm64 --show-bin-path)/MagicTap"
  X86_64_BIN="$(swift build -c release --triple x86_64-apple-macosx13.0 --scratch-path .build/x86_64 --show-bin-path)/MagicTap"
  lipo -create "$ARM64_BIN" "$X86_64_BIN" -output "$APP/Contents/MacOS/MagicTap"
else
  echo "==> Building MagicTap $VERSION ($BUILD_NUMBER) [native release]…"
  swift build -c release
  BIN_DIR="$(swift build -c release --show-bin-path)"
  cp "$BIN_DIR/MagicTap" "$APP/Contents/MacOS/MagicTap"
fi

chmod +x "$APP/Contents/MacOS/MagicTap"
cp resources/AppIcon.icns "$APP/Contents/Resources/"
cp -R resources/loc/*.lproj "$APP/Contents/Resources/"
cp resources/PrivacyInfo.xcprivacy "$APP/Contents/Resources/"

cat > "$APP/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>MagicTap</string>
  <key>CFBundleDisplayName</key><string>MagicTap</string>
  <key>CFBundleExecutable</key><string>MagicTap</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string></array>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>${VERSION}</string>
  <key>CFBundleVersion</key><string>${BUILD_NUMBER}</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSSupportsAutomaticGraphicsSwitching</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 yuhan0501. MIT License.</string>
</dict></plist>
PL

if [ "$SIGN_ID" = "-" ]; then
  codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
else
  codesign --force --sign "$SIGN_ID" --identifier "$BUNDLE_ID" \
    --options runtime --timestamp \
    --entitlements resources/MagicTap.entitlements \
    "$APP"
fi

echo "==> Verifying signature and architectures…"
codesign --verify --deep --strict --verbose=2 "$APP"
codesign -dv --verbose=2 "$APP" 2>&1 | grep -E "^(Identifier|TeamIdentifier|Signature|Authority|Format|CodeDirectory)" || true
lipo -info "$APP/Contents/MacOS/MagicTap"

if [ "$NO_INSTALL" -eq 0 ]; then
  pkill -x MagicTap || true
  sleep 0.3
  rm -rf /Applications/MagicTap.app
  cp -R "$APP" /Applications/
  echo "installed /Applications/MagicTap.app"
else
  echo "built $APP (skipped install)"
fi
