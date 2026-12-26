# AirPodsKeepAlive (with Live Audio Quality Menu)

Modified fork of [`KhunakornSinthudech/AirPodsKeepAlive`](https://github.com/KhunakornSinthudech/AirPodsKeepAlive) (MIT License) for **macOS 26 Tahoe + Intel Bluetooth (`AC 9560`)**.

## What It Fixes
On macOS 26 Tahoe Hackintoshes with Intel Bluetooth, AirPods connect fine but native apps (`Apple Music`, `QuickTime`, `mpv`) go silent and drop after ~3 seconds with `A2DP packet flushed: Audio Queue full` / `STATUS 708` (`Connection Timeout`). Keeping an inaudible WebKit audio stream alive (same path Safari uses) prevents the drop.

## Changes Added Over Upstream `v1.1`
1. **Live Audio Quality in the Menu Bar Dropdown** (refreshes every time you open the menu, `0.0%` idle CPU):
   - **Output**: Device name, channels, sample rate, and active profile (`A2DP ~256k AAC` vs `⚠️ HFP/SCO Mono!`)
   - **Input Mic**: Device name & sample rate (with `⚠️` warning if a Bluetooth mic is selected as default input)
   - **Bluetooth Link**: Async `RSSI dBm`, AirPods `L / R / Case` battery %, and firmware version
   - **Menu-bar icon tooltip**: Shows live output summary on hover
2. **Clean JS Evaluation**: Fixed the harmless `WKErrorDomain Code=5` warning when `evaluateJavaScript` received a JS `Promise` from `audio.play()`.

## Build & Install
```bash
bash build.sh
pkill -x AirPodsKeepAlive || true
cp -R build/AirPodsKeepAlive.app /Applications/AirPodsKeepAlive.app
xattr -cr /Applications/AirPodsKeepAlive.app

# Include mpv alongside Music / QuickTime / Podcasts:
defaults write local.airpods-keepalive WatchedApps -array \
  com.apple.Music com.apple.QuickTimePlayerX com.apple.podcasts io.mpv

open -a /Applications/AirPodsKeepAlive.app
```

> **Note:** macOS does not expose live real-time Bluetooth AAC bitrate kbps without `PacketLogger`, so the menu reports verified CoreAudio output format (`2ch @ 48 kHz` A2DP stereo vs `1ch @ 8 kHz` HFP/SCO mono).

## Credits
Original project and MIT license: [`KhunakornSinthudech/AirPodsKeepAlive`](https://github.com/KhunakornSinthudech/AirPodsKeepAlive).
