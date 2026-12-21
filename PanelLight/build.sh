#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
APP="/Applications/PanelLight.app"
PLIST="$HOME/Library/LaunchAgents/local.panellight.plist"

echo "Building PanelLight.app..."
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$DIR/Info.plist" "$APP/Contents/Info.plist"

swiftc -O \
  -framework Cocoa \
  -framework Carbon \
  -framework IOKit \
  "$DIR/main.swift" \
  -o "$APP/Contents/MacOS/PanelLight"

codesign --force --sign - "$APP"
echo "Installed: $APP"

if [[ "${1:-}" == "--autostart" ]]; then
  mkdir -p "$HOME/Library/LaunchAgents"
  cat > "$PLIST" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>local.panellight</string>
	<key>ProgramArguments</key>
	<array>
		<string>/Applications/PanelLight.app/Contents/MacOS/PanelLight</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<false/>
</dict>
</plist>
EOF
  plutil -lint "$PLIST"
  echo "Launch at Login enabled: $PLIST"
fi

open "$APP"
echo "PanelLight launched!"
