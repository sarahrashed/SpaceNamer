#!/bin/bash
# Builds SpaceNamer.app. Pass --install to copy it into ~/Applications.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
APP="build/SpaceNamer.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/SpaceNamer "$APP/Contents/MacOS/SpaceNamer"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>SpaceNamer</string>
  <key>CFBundleIdentifier</key><string>local.spacenamer</string>
  <key>CFBundleExecutable</key><string>SpaceNamer</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP" >/dev/null
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
  mkdir -p "$HOME/Applications"
  rm -rf "$HOME/Applications/SpaceNamer.app"
  cp -R "$APP" "$HOME/Applications/"
  echo "Installed to ~/Applications/SpaceNamer.app"
fi
