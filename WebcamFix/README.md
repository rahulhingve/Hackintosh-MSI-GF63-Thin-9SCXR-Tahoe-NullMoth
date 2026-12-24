# Built-in Webcam Low-Light Fix (SunplusIT `0x5986:0x211b`)

On the **MSI GF63 Thin 9SCXR**, the built-in **HD Webcam (`SunplusIT Inc`, `0x5986:0x211b`)** works out of the box on macOS 26 Tahoe, **but looks very dark / blackish indoors** compared to Windows.

## Root Cause
macOS leaves the camera's UVC hardware register **`auto-exposure-priority = 0`** (locked constant 30 fps frame rate), preventing the sensor from slowing exposure down in low light.

It also resets back to `0` on **boot**, **sleep/wake**, and every time you toggle the MSI **`Fn+F6` hardware camera kill switch** (which physically detaches and re-attaches the USB device).

## Fix (Instant, `0.0%` CPU — No Polling)
1. Compile [`jtfrey/uvc-util`](https://github.com/jtfrey/uvc-util) (MIT, ~43 KB, zero Homebrew needed) and install it to `~/.local/bin/uvc-util` (outside `~/Desktop` to avoid TCC blocks).
2. Compile [`webcam-watch.m`](webcam-watch.m) — a lightweight IOKit `kIOFirstMatchNotification` daemon (`0.0%` CPU / `0.0%` RAM) that **instantly (~0.3s)** re-applies and verifies `auto-exposure-priority=1` on boot, wake, and `Fn+F6` OFF → ON re-attach.

## Quick Setup
```bash
mkdir -p ~/.local/bin

# 1. Build uvc-util
git clone --depth 1 https://github.com/jtfrey/uvc-util.git /tmp/uvc-util
clang -O2 -fno-objc-arc -Wno-deprecated-declarations \
  -framework Foundation -framework IOKit \
  -o ~/.local/bin/uvc-util /tmp/uvc-util/src/*.m
codesign --force --sign - ~/.local/bin/uvc-util
rm -rf /tmp/uvc-util

# 2. Build instant IOKit watcher daemon
clang -O2 -fobjc-arc -framework Foundation -framework IOKit \
  -o ~/.local/bin/webcam-watch WebcamFix/webcam-watch.m
codesign --force --sign - ~/.local/bin/webcam-watch

# 3. Install LaunchAgent (auto-starts at login, instant Fn+F6 recovery)
cat > ~/Library/LaunchAgents/local.webcamfix.plist <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>local.webcamfix</string>
  <key>ProgramArguments</key>
  <array>
    <string>$HOME/.local/bin/webcam-watch</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
</dict>
</plist>
EOF

launchctl load -w ~/Library/LaunchAgents/local.webcamfix.plist
```

### Verify
```bash
~/.local/bin/uvc-util -V 0x5986:0x211b -g auto-exposure-priority
tail -n 10 ~/Library/Logs/webcamfix.log
```

## Notes
- `power-line-frequency = 1` (50 Hz) is already the default on this module.
- [`apply-webcam-fix.sh`](apply-webcam-fix.sh) is also included if you prefer a standalone CLI script instead of the daemon.
- **Portrait blur (`f` icon) / Studio Light** in FaceTime Control Center are **not** available for built-in Intel `MacBookPro16,1` 720p webcams (Apple restricts that effect to Apple Silicon Neural Engine).
