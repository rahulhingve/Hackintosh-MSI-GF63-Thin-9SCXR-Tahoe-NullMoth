# Built-in Webcam Low-Light Fix (SunplusIT `0x5986:0x211b`)

On the **MSI GF63 Thin 9SCXR**, the built-in **HD Webcam (`SunplusIT Inc`, `0x5986:0x211b`)** works out of the box on macOS 26 Tahoe, **but looks very dark / blackish indoors** compared to Windows.

## Root Cause
macOS leaves the camera's UVC hardware register **`auto-exposure-priority = 0`** (locked constant 30 fps frame rate), preventing the sensor from slowing exposure down in low light.

## Fix
Set **`auto-exposure-priority = 1`** (dynamic frame rate / low-light auto-exposure enabled) using [`jtfrey/uvc-util`](https://github.com/jtfrey/uvc-util) (MIT License, ~43 KB, zero Homebrew needed).

## Quick Setup
```bash
git clone --depth 1 https://github.com/jtfrey/uvc-util.git /tmp/uvc-util
clang -O2 -fno-objc-arc -Wno-deprecated-declarations \
  -framework Foundation -framework IOKit \
  -o uvc-util /tmp/uvc-util/src/*.m
rm -rf /tmp/uvc-util

# Test immediately:
./uvc-util -V 0x5986:0x211b -s auto-exposure-priority=1 -g auto-exposure-priority
```

### Auto-Apply on Every Login (Optional)
Create `~/Library/LaunchAgents/local.webcamfix.plist` pointing to `apply-webcam-fix.sh` (with `RunAtLoad = true`) and load it:
```bash
launchctl load -w ~/Library/LaunchAgents/local.webcamfix.plist
```

## Notes
- `power-line-frequency = 1` (50 Hz) is already the default on this module.
- **Portrait blur (`f` icon) / Studio Light** in FaceTime Control Center are **not** available for built-in Intel `MacBookPro16,1` 720p webcams (Apple restricts that effect to Apple Silicon Neural Engine).
