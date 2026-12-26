# Hackintosh — MSI GF63 Thin 9SCXR (macOS 26 Tahoe + NullMoth GTX 1650 Max-Q)

![macOS](https://img.shields.io/badge/macOS-26.7.4%20Tahoe-blue)
![OpenCore](https://img.shields.io/badge/OpenCore-DBG--109--2026--10--21-black)
![SMBIOS](https://img.shields.io/badge/SMBIOS-MacBookPro16%2C1-lightgrey)
![GPU](https://img.shields.io/badge/GTX%201650%20Max--Q-NullMoth%203.4.1%20(Metal%204)-76b900)
![Audio](https://img.shields.io/badge/Audio-SimpleHDA%201.0.3%20(shdaid%3D29)-orange)

OpenCore EFI, documented post-install fixes, and native hardware brightness utility (**PanelLight**) for running **macOS 26.7.4 Tahoe (`25G429`)** on the **MSI GF63 Thin 9SCXR** — built on top of [nullmoth/1401](https://github.com/nullmoth/1401) **v3.4.1** with the **NVIDIA GeForce GTX 1650 Max-Q** active via **NullMoth (Metal 4)**.

> [!IMPORTANT]
> **SMBIOS values (`SystemSerialNumber`, `MLB`, `SystemUUID`, `ROM`) have been sanitized.**
> Generate fresh values using [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) with model **`MacBookPro16,1`** before signing into Apple ID / iCloud.

> [!NOTE]
> **Other EFI repos for this exact laptop:**
> - macOS Sonoma / Sequoia (iGPU-only): [Hackintosh-Msi-GF63-Thin-9SCXR-Sonoma](https://github.com/rahulhingve/Hackintosh-Msi-GF63-Thin-9SCXR-Sonoma)
> - macOS Ventura (older): [Hackintosh-MSI-GF63-Thin-9SCXR](https://github.com/rahulhingve/Hackintosh-MSI-GF63-Thin-9SCXR)

---

## Hardware Specifications

| Component | Details | Hardware / PCI ID |
|---|---|---|
| **Model** | MSI GF63 Thin 9SCXR | BIOS `E16R4IMS.505` (2020-05-11) |
| **CPU** | Intel Core i7-9750H (6C/12T, Coffee Lake-H) | — |
| **RAM** | 16 GB | — |
| **iGPU** | Intel UHD Graphics 630 *(drives eDP + HDMI — muxless Optimus)* | `8086:3E9B` (spoofed `0x3E92`) |
| **dGPU** | NVIDIA GeForce GTX 1650 with Max-Q Design (4 GB, Turing TU117M) | `10DE:1F99` |
| **Internal Panel** | AUO `B156HAN02.1` 15.6" 1080p eDP | Vendor `0x06AF`, Product `0x21ED` |
| **Audio** | Realtek ALC235 + Intel Display Audio | `10EC:0235` / `8086:280B` (`HDAS` `8086:A348`) |
| **Wi-Fi / BT** | Intel Wireless-AC 9560 160MHz | `8086:A370` |
| **Ethernet** | Realtek PCIe GbE (RTL8168/8111) | `10EC:8168` |
| **Webcam** | SunplusIT Inc HD Webcam (UVC) | `5986:211B` |
| **Storage** | Kingston `OM8PCP3512F-AI1` 512 GB NVMe (GPT) | Dual-boot with Windows |

---

## Status Summary (Tested on macOS 26.7.4, Build `25G429`)

### Working
| Feature | Status | Details |
|---|---|---|
| **Boot & OS** | ✅ Working | macOS 26.7.4 Tahoe (`MacBookPro16,1`), OpenCore `DBG-109-2026-10-21` — **USB-free internal SSD boot (`disk0s1`) verified** |
| **Fast Boot / Internal Display On** | ✅ Working | Fixed `2m 15s` black-screen delay using `nvrmsettle=10000` (was waiting 100s on muxless Turing BAR1) |
| **Intel UHD 630 (iGPU)** | ✅ Working | Metal 3, 1536 MB, internal `1920x1080` eDP |
| **NVIDIA GTX 1650 Max-Q (dGPU)** | ✅ Working | **4 GB VRAM, Metal 4** via **NullMoth 3.4.1** + `NMTrust` *(headless/compute GPU — About This Mac shows UHD 630 because eDP & HDMI are wired to iGPU)* |
| **Adobe Premiere Pro (GPU)** | ✅ Verified Working | Confirmed via **Activity Monitor → GPU History**: **GTX 1650 Max-Q** actively spikes during timeline playback/editing *(see screenshot below)* |
| **External HDMI Video** | ✅ Working | Tested on **`G25F2A` at `1920x1080 @ 120Hz`** via `con2`, `busId=02`, `flags=87010000` |
| **Internal Speakers, Mic & Line-In** | ✅ Working | **`SimpleHDA v1.0.3`** (`shdaid=29`, `nmxaudio=0`, `alcdelay=1000`, `shda-lang=en`) — no root patch, preserves `NMTrust` |
| **AirPods Pro (Bluetooth Audio)** | ✅ Verified Working | Apple Music (**Dolby Atmos**), battery %, **Listening Modes** (Off / Transparency / Adaptive / Noise Cancellation), **Conversation Awareness**, media controls *(see screenshot below)*. For native apps (`Music`, `QuickTime`, `mpv`), use [**`AirPodsKeepAlive/`**](AirPodsKeepAlive/README.md) (fork with **live Audio Quality menu**: output ch/kHz, A2DP vs SCO, input warning, RSSI & battery — fixes the macOS 26 Tahoe `STATUS 708` disconnect loop!). |
| **3.5mm Headphone Jack** | ✅ Worked on NMXAudio | Confirmed on `NMXAudio` (`Left Analog`). Needs quick re-test on `SimpleHDA` (`shdaid=29`). |
| **Built-in Display Brightness** | ✅ Working via `PanelLight` | Native Control Center slider is greyed out on Tahoe `26.7.4`; [**`PanelLight.app`**](PanelLight/README.md) drives real hardware `bklt` PWM (`5%–100%` slider, HUD, **`⌥F9`/`⌥F10`** & **`⌃⌥-`/`⌃⌥=`**) |
| **Volume Keys** | ✅ Working | Active once audio output devices exist |
| **Webcam** | ✅ Fixed & Working | `SunplusIT 5986:211B` was very dark indoors because macOS defaulted `auto-exposure-priority=0` (and MSI `Fn+F6` resets it). Fixed permanently via [**`WebcamFix/`**](WebcamFix/README.md) (`webcam-watch` 0% CPU IOKit daemon re-applies `auto-exposure-priority=1` instantly on boot, wake & `Fn+F6`). |
| **Wi-Fi** | ✅ Working | `itlwm.kext` (2.3.0) + HeliPort app *(see [UxPlay `v1.74-macos`](https://github.com/rahulhingve/UxPlay/releases/tag/v1.74-macos) for AirPlay screen mirroring over LAN)* |
| **Ethernet** | ✅ Working | `RealtekRTL8111.kext` (2.4.2) |
| **Keyboard & Trackpad** | ✅ Working | `VoodooPS2Controller` (2.3.8) + `VoodooI2C` (2.9.1) + `VoodooI2CHID` |
| **Code Signing (`NMTrust`)** | ✅ Enabled | Keeps macOS code signing on while allowing NullMoth driver files to load |

### Not Working / Known Bugs
| Feature | Status | Cause / Notes |
|---|---|---|
| **HDMI Monitor Audio (`G25F2A`)** | ❌ Not Working (Paused) | `FB2` reports `fIsHDMI=1, fEnableAudio=1, audio-codec-info=<02010600>` and `hda-gfx="onboard-1"` + `alctcsel=1` are set on both `IGPU` & `HDEF`, yet `AppleHDAController`'s `CodecList` only sees `Address 0` (`ALC235`), never `Address 2` (`8086:280B`). See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md). |
| **Native Control Center Brightness Slider** | ❌ Greyed Out | `corebrightnessd` fails to create `DSIICDevice` on Tahoe `26.7.4`, and `IODisplayParameters` only exposes `bklt` (not `brightness`). See [acidanthera/bugtracker #2560](https://github.com/acidanthera/bugtracker/issues/2560) and [PanelLight/README.md](PanelLight/README.md). |
| **Native MSI Fn Brightness Keys** | ⚠️ Blocked by OS slider | `SSDT-MSI-FNKEY.aml` (`e077=6b`, `e078=71`) and `BrightnessKeys.kext` are loaded, but macOS `DisplayServices` refuses brightness changes. Use `PanelLight` hotkeys **`⌥F9`/`⌥F10`** instead. |
| **Built-in Webcam Portrait Blur (`f` icon)** | ❌ Not Supported (Apple limit) | Even on a real Intel `MacBookPro16,1`, macOS does **not** enable Portrait Mode / background blur on the built-in 720p camera (requires Apple Silicon Neural Engine). |
| **iPhone Continuity Camera** | ❌ Black Screen | iPhone appears in camera list via Bluetooth/iCloud discovery, but wireless video streaming requires **AWDL**, which `itlwm.kext` does not provide — FaceTime shows a black screen. |
| **`NMXAudio` Internal Speakers** | ❌ Silent (Replaced) | `NMXAudio 1.0.0` (bundled with NullMoth 3.4.1) plays fine on 3.5mm jack (`Left Analog`), but leaves built-in speakers silent (missing MSI `ALC235` EAPD/amp init) and timed out on HDMI `address 2`. Replaced cleanly by `SimpleHDA v1.0.3` + `nmxaudio=0`. |
| **AirPods Pro Disconnect in Native Apps (`mpv`/`Music`/`QuickTime`)** | ✅ Workaround Verified | Known macOS 26 Tahoe + Intel BT bug: A2DP connects cleanly, plays silence, then drops after ~3s with `A2DP packet flushed: Audio Queue full` / `STATUS 708` (`Connection Timeout`). Disabling `IntelBTPatcher` did **not** fix it. **Fix:** install [`AirPodsKeepAlive v1.1`](https://github.com/KhunakornSinthudech/AirPodsKeepAlive/releases/tag/v1.1) (keeps a WebKit audio stream open when watched apps like `io.mpv` / `com.apple.Music` run on Bluetooth; **full `2ch 48 kHz` A2DP stereo verified**). Also prefer **5 GHz Wi-Fi** and keep Sound **Input → Built-in Microphone**. |
| **`nvrtd3=1` Idle GPU Deep Sleep** | ❌ Broken in NullMoth `3.4.1` | Requires `nvrtd3res=\_SB.PCI0.PEG0.PEGP`, which returns `0xe00002c2` (`kIOReturnBadArgument`) pre-login, and post-login all idle `IOAccelNVRMBridge` clients are counted as `"of other kinds"` (`42 of other kinds`). Reported upstream: [nullmoth/nvidia-macos-driver#672](https://github.com/nullmoth/nvidia-macos-driver/issues/672#issuecomment-7961074864). |
| **NullMoth `NVRM` Boot Guard Warning** | ⚠️ Watch out | Because GTX 1650 has `0` direct displays (muxless Optimus), `NVRM` logs `boot guard: start 2 without a display`. Still running fine on `26.7.4`, but monitor `system_profiler SPDisplaysDataType`. |

### Untested
- Sleep / Wake (including dGPU power LED behavior — red = dGPU on, white = dGPU off)
- Battery drain benchmarks with GTX 1650 enabled vs iGPU-only
- DaVinci Resolve / Blender / Final Cut Pro GTX 1650 Metal 4 rendering & H.264/HEVC encode *(Adobe Premiere Pro GPU activity is verified!)*
- NullMoth **Hybrid laptop mode** (`nmhybrid=1` / `NMIntelFB`)
- AirDrop / Continuity / Handoff (not expected with `itlwm` + HeliPort)
- USB 3.x / Type-C port speeds & mapping (`UTBDefault.kext` currently used)
- Bluetooth audio / pairing stability on macOS 26 *(AirPods Pro verified working! Other BT devices untested)*
- 3.5mm headphone jack + mic switch under `SimpleHDA` (`shdaid=29`)
- External monitor DDC/CI brightness control

---

## Verified Proof Screenshots

### Adobe Premiere Pro (GPU)
Activity Monitor → GPU History showing **NVIDIA GeForce GTX 1650 with Max-Q Design** actively spiking during editing alongside the built-in Intel UHD 630 (`Intel® KBL Unknown`):

![GTX 1650 Max-Q GPU History](docs/gpu-history-gtx1650.jpg)

### AirPods Pro + Apple Music (Dolby Atmos)
Verified Bluetooth audio playback (**Dolby Atmos**), battery percentage, **Listening Modes** (Off / Transparency / Adaptive / Noise Cancellation), **Conversation Awareness**, and media controls:

![AirPods Pro Apple Music Dolby Atmos](docs/airpods-pro-music.jpg)

---

## Key Modifications Made on Top of `1401` v3.4.1

1. **HDMI Fix (`1920x1080 @ 120Hz`)** — `DeviceProperties -> PciRoot(0x0)/Pci(0x2,0x0)`:
   - `AAPL,ig-platform-id` = `0900a53e`, `device-id` = `923e0000` (`0x3E92`), `AAPL,GfxYTile` = `01000000`
   - `framebuffer-con2-enable` = `01000000`
   - `framebuffer-con2-alldata` = `02020a000008000087010000` (**`con2`, `busId=02`, pipe `0a`, HDMI `00080000`, flags `87010000`**)
   - `enable-lspcon-support` = `01000000` *(NO `framebuffer-conX-has-lspcon` — that broke probing with `WriteAUX`/`ReadAUX` timeouts!)*
   - `enable-hdmi-dividers-fix` = `01000000`, `hda-gfx` = `"onboard-1"`
   - *Note:* `busId` `01`, `05`, and `06` all failed with `DP-EDID set offset failed: 0xe00002d6` before we found `busId=02` on `con2`!

2. **Fast Boot Fix (removes ~90s black-screen delay)**:
   - Added **`nvrmsettle=10000`** to `boot-args` (per `1401`'s own Turing muxless rule — without it `NVRM` waits `100000 ms` holding the IOKit registry lock while internal eDP stays black).

3. **Clean macOS 26 Audio Fix (No Root Patch)**:
   - Added [**`laobamac/SimpleHDA` v1.0.3**](https://github.com/laobamac/SimpleHDA) right after `Lilu.kext` (`MinKernel = 25.0.0`, `DisableLinkeditJettison = true`, SHA-256 verified).
   - No separate `AppleALC.kext` needed (ALC235 is built into `SimpleHDA`).
   - Added `boot-args`: **`nmxaudio=0 shdaid=29 shda-lang=en alcdelay=1000 alctcsel=1`**
   - Added `DeviceProperties`: `hda-gfx = "onboard-1"` and `alctcsel = 01000000` on `PciRoot(0x0)/Pci(0x1f,0x3)` (`HDEF`), plus `alctcsel = 01000000` on `IGPU`.
   - *Do NOT enable `NMHDA.kext` on macOS 26 (macOS 15 only).*

4. **Backlight & Display Flags**:
   - Switched `-igfxblt -igfxbls` → **`-igfxblr`** + **`enable-backlight-registers-fix = 01000000`** (per [acidanthera/bugtracker #2560](https://github.com/acidanthera/bugtracker/issues/2560) for Tahoe `26.7+`).
   - Kept `-noDC9 igfxonln=1 agdpmod=vit9696 igfxfw=2 igfxagdc=0 -igfxcdc -igfxdbeo` and removed `nvrmacpibl=1` (Intel UHD 630 drives the panel).
   - Added **`SSDT-MSI-FNKEY.aml`** (`e077=6b`, `e078=71`).
   - Disabled **`SSDT-ALS0.aml`** (tested against `corebrightnessd`).
   - Added [**`PanelLight`**](PanelLight/README.md) (native Swift menu-bar hardware `bklt` PWM controller + HUD + hotkeys).

### Active `boot-args`
```text
-v debug=0x100 keepsyms=1 -vi2c-force-polling -ibtcompatbeta revpatch=sbvmm nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth gfxrst=4 -noDC9 igfxonln=1 agdpmod=vit9696 igfxfw=2 igfxagdc=0 -igfxcdc -igfxdbeo nvrmsettle=10000 nmxaudio=0 shdaid=29 shda-lang=en alcdelay=1000 alctcsel=1 -igfxblr
```
*(Optional later toggle in `1401.app`: `nvrtd3=1` for idle GPU deep sleep.)*

---

## Required BIOS Settings (`E16R4IMS.505`)
- **Disable**: Fast Boot, Secure Boot, VT-d, CSM (UEFI only)
- **Enable**: Boot Mode UEFI, SATA Mode AHCI, Hyper-Threading
- **Above 4G Decoding**: Enabled (already `yes` on this machine; BAR1 stays `256 MB` on GTX 1650 Max-Q mobile)

---

## Kexts & ACPI Summary

<details>
<summary>Enabled Kexts (click to expand)</summary>

| Kext | Version | Purpose |
|---|---|---|
| `Lilu.kext` | 1.7.3 | Kernel patcher framework |
| `SimpleHDA.kext` | 1.0.3 | macOS 26 `AppleHDA` + built-in `AppleALC` (`shdaid=29`) |
| `NMTrust.kext` | 1.0.0 | NullMoth code-signing trust helper |
| `WhateverGreen.kext` | 1.7.2 | Intel UHD 630 graphics & HDMI patches |
| `VirtualSMC.kext` + plugins | 1.3.9 | SMC emulation (`BatteryManager`, `LightSensor`, `Processor`, `SuperIO`) |
| `itlwm.kext` | 2.3.0 | Intel AC 9560 Wi-Fi (use with **HeliPort**) |
| `IntelBluetoothFirmware.kext` | 2.5.0 | Intel Bluetooth firmware |
| `IntelBTPatcher.kext` | 2.5.0 | Intel Bluetooth patcher *(disable if `IOGMD` panic occurs)* |
| `BlueToolFixup.kext` | 2.7.3 | Bluetooth stack fix |
| `RealtekRTL8111.kext` | 2.4.2 | Realtek GbE Ethernet |
| `VoodooI2C.kext` + `VoodooI2CHID.kext` | 2.9.1 / 1.0 | I2C precision trackpad |
| `VoodooPS2Controller.kext` | 2.3.8 | PS/2 keyboard / trackpad / mouse (`VoodooInput` disabled inside PS2) |
| `BrightnessKeys.kext` | — | ACPI brightness key events |
| `ECEnabler.kext` | 1.0.6 | Battery percentage without EC DSDT patches |
| `NVMeFix.kext` | 1.1.4 | NVMe power management |
| `RestrictEvents.kext` | 1.1.7 | `revpatch=sbvmm` / CPU & memory reporting |
| `USBToolBox.kext` + `UTBDefault.kext` | — / 1.0 | Temporary default USB mapping |
| `XHCI-unsupported.kext` | 0.9.2 | XHCI controller compatibility |

Disabled (staged only): `AMFIPass.kext`, `NMKbdBacklight.kext`, `NMHDA.kext`.

</details>

<details>
<summary>ACPI Tables (click to expand)</summary>

- Enabled: `SSDT-SBUS`, `SSDT-GPI0`, `SSDT-MCHC`, `SSDT-PMC`, `SSDT-PLUG`, `SSDT-PNLF`, `SSDT-RTCAWAC`, `SSDT-USBX`, `SSDT-XOSI`, `SSDT-MSI-FNKEY`
- Disabled: `SSDT-ALS0`
- Renames: `GPI0 _STA to XSTA`, `PNLF to XNLF`, `_OSI to XOSI`

</details>

---

## How to Use This EFI
1. Keep **Windows' 100 MB EFI (`disk0s1`) untouched** — boot OpenCore from a **USB stick** formatted FAT32 while testing.
2. Copy `EFI/` from this repo to the root of your USB's FAT32 EFI partition.
3. Open `EFI/OC/config.plist` with ProperTree / PlistEdit Pro and fill in fresh **`MacBookPro16,1`** values generated with **GenSMBIOS**:
   - `SystemSerialNumber`, `MLB`, `SystemUUID`, `ROM`
4. Install **macOS 26 (Tahoe)** onto a dedicated APFS partition (offline full installer recommended — online recovery hits `PKDownloadError error 8` on 5 GB RAM disk).
5. Install the **NullMoth NVIDIA driver 3.4.1** using [nullmoth/1401](https://github.com/nullmoth/1401) (`1401.app`) — *driver archives are NOT bundled in this repo*.
6. Install **HeliPort** for Wi-Fi (`itlwm.kext`).
7. Build and run [**`PanelLight`**](PanelLight/README.md) for built-in display brightness:
   ```bash
   chmod +x PanelLight/build.sh
   ./PanelLight/build.sh --autostart
   ```

---

## Credits
- [Acidanthera](https://github.com/acidanthera) — OpenCore, Lilu, WhateverGreen, VirtualSMC, BlueToolFixup, NVMeFix, RestrictEvents, BrightnessKeys
- [NullMoth](https://github.com/nullmoth) — `1401` & `nvidia-macos-driver` (GTX 1650 Max-Q Metal 4 on macOS 26!)
- [laobamac](https://github.com/laobamac/SimpleHDA) — `SimpleHDA` (macOS 26 `AppleHDA` + built-in `AppleALC`)
- [OpenIntelWireless](https://github.com/OpenIntelWireless) — `itlwm`, `IntelBluetoothFirmware`, `IntelBTPatcher`, HeliPort
- [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C), [Mieze](https://github.com/Mieze/RTL8111_driver_for_OS_X), [1Revenger1](https://github.com/1Revenger1/ECEnabler), [Dortania](https://dortania.github.io/OpenCore-Install-Guide/)

## Disclaimer
Use at your own risk. Always keep a backup bootable USB and never overwrite a working Windows EFI without backups.
