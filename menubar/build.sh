#!/bin/bash
# N1 Autoheal menü uygulamasını derler, ~/Applications'a kurar ve girişte açılmasını ayarlar.
set -e
cd "$(dirname "$0")"
APP="$HOME/Applications/N1 Autoheal.app"
AGENT="$HOME/Library/LaunchAgents/com.n1wifi.autoheal.menu.plist"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
swiftc -O -swift-version 5 main.swift -o "$APP/Contents/MacOS/N1Autoheal"
cat > "$APP/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>com.n1wifi.autoheal.menu</string>
  <key>CFBundleName</key><string>N1 Autoheal</string>
  <key>CFBundleExecutable</key><string>N1Autoheal</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PL
codesign --force --sign - "$APP"

cat > "$AGENT" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.n1wifi.autoheal.menu</string>
  <key>ProgramArguments</key><array><string>/usr/bin/open</string><string>-a</string><string>$APP</string></array>
  <key>RunAtLoad</key><true/>
</dict></plist>
PL
launchctl bootout "gui/$(id -u)/com.n1wifi.autoheal.menu" 2>/dev/null || true
pkill -x N1Autoheal 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$AGENT"
echo "Kuruldu: $APP"
