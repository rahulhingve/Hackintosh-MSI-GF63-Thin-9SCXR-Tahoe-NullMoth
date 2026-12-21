# PanelLight — Native Hardware Backlight (`bklt`) Controller

A lightweight, native Swift/AppKit menu-bar utility built specifically for **macOS 26 (Tahoe)** on the **MSI GF63 Thin 9SCXR** (and similar Intel UHD 630 laptops where the native Control Center brightness slider stays greyed out).

## Why This Exists
On **macOS 26.7.4 (`25G429`)** with `MacBookPro16,1` SMBIOS and Intel UHD 630 (`AUO B156HAN02.1` panel):
- `AppleIntelFramebuffer@0` (`IOBacklightHandlerID`) is properly linked to `AppleIntelPanelA` and `PNLF` (`_UID = 19`).
- `IODisplaySetFloatParameter("bklt", level)` **works directly on hardware PWM** (`0.05`–`1.00`, `kIOReturnSuccess`).
- However, `IODisplayGetFloatParameter("brightness")` returns `kIOReturnUnsupported` (`0xe00002c7`), `DisplayServicesCanChangeBrightness()` returns `false`, and `corebrightnessd` logs:
  ```text
  failed to create DSIICDevice
  Failed to create new HID or IIC device for displayID 0x2bc87b40
  failed to start container for display ID 734559040
  ```
- Neither `-igfxblt` + `-igfxbls` nor `-igfxblr` + `enable-backlight-registers-fix` (see [acidanthera/bugtracker #2560](https://github.com/acidanthera/bugtracker/issues/2560)) nor disabling `SSDT-ALS0.aml` unlocked the native Control Center slider on Tahoe `26.7.4`.

`PanelLight` bypasses the broken `DisplayServices` layer and drives the **real hardware `bklt` register** directly — no kexts, no root patches, no Accessibility permissions required.

## Features
- **Targets only the built-in display** (`AppleBacklightDisplay`) — never touches external HDMI monitors.
- **Menu bar icon (`sun.max.fill`)** with smooth `5%–100%` slider (5% floor so you can't black out the screen).
- **Global hotkeys** (Carbon `RegisterEventHotKey`, zero Accessibility prompt) with a transient macOS-style HUD:
  - **`⌥ + F9`** (Brightness Down) / **`⌥ + F10`** (Brightness Up)
  - **`⌃ + ⌥ + -`** (Brightness Down) / **`⌃ + ⌥ + =`** (Brightness Up)
- **Remembers last brightness** across restarts and supports **Launch at Login**.

## Build & Install
Requires Xcode Command Line Tools (`xcode-select --install`).

```bash
chmod +x PanelLight/build.sh
./PanelLight/build.sh --autostart
```

*(Omit `--autostart` if you don't want the LaunchAgent installed automatically; you can also toggle Launch at Login from the menu bar.)*

## Uninstall
```bash
pkill -x PanelLight || true
rm -rf /Applications/PanelLight.app "$HOME/Library/LaunchAgents/local.panellight.plist"
```
