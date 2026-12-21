# Deep Troubleshooting & Log Notes

Technical findings captured directly from live **macOS 26.7.4 (`25G429`)** boots on the **MSI GF63 Thin 9SCXR**.

---

## 1. HDMI Video Debugging (`busId` History)

The MSI GF63 Thin 9SCXR is **muxless Optimus** — both eDP and HDMI are wired to **Intel UHD 630 (`8086:3E9B`)**.

| Attempt | `AAPL,ig-platform-id` | `device-id` | Connector Patch | LSPCON | Result |
|---|---|---|---|---|---|
| Stock `1401` | `0900a53e` | `9b3e0000` | none (`@1`/`@2` = DP `00040000`) | off | No HDMI |
| Step 1 | `0900a53e` | `9b3e0000` | `con1`, `busId=01`, HDMI `00080000`, `c7010000` | `enable` + `con1-has-lspcon` | `FB1`: `WriteAUX`/`ReadAUX` timeout, `DP-EDID set offset failed: 0xe00002d6` |
| Step 2 | `0000a53e` | `a53e0000` | `con1`, `busId=01`, HDMI `00080000`, `c7010000` | `enable` + `con1-has-lspcon` | Same timeout (`0xe00002d6`) |
| Step 3 | `0000a53e` | `a53e0000` | `con1` `busId=01` + `con2` `busId=05`, HDMI | off | Both `bus=1` and `bus=5` timed out (`0xe00002d6`) |
| **Step 4 (Working!)** | **`0900a53e`** | **`923e0000`** | **`con2`, `busId=02`, pipe `0a`, HDMI `00080000`, `87010000`** | `enable-lspcon-support` only | **`G25F2A` `1920x1080 @ 120Hz`**, `fIsHDMI=1`, `fEnableAudio=1`, `audio-codec-info=<02010600>` |

Key lesson: `busId` `01`, `05`, and `06` are NOT the physical HDMI port on this laptop. **`con2` with `busId=02` and `flags=87010000`** works.

---

## 2. Internal Display 2–4 Min Black Screen (`nvrmsettle`)

- **Symptom**: After installing NullMoth 3.4.1, HDMI lit up with UEFI/boot text while the internal screen stayed black for **~2m 15s**.
- **Root cause (kernel log)**:
  ```text
  NVRM-xnu: auto-go: go(2) in 100000 ms on its own thread (BAR1 not placed); registry held busy until the display is armed
  NVRM-xnu: auto-go: heads published mask 0x0 (0 of nvfbheads 4) after 20 s
  NVRM-xnu: auto-go: accelerator level 1 NEVER took after 11 tries
  ```
  GTX 1650 Max-Q (`10DE:1F99`, class `03.02`) has a `256 MB` BAR1 ceiling on this laptop and `0` attached displays, so without `nvrmsettle=` `NVRM` defaulted to `100000 ms` (100 s) wait.
- **Fix**: Adding **`nvrmsettle=10000`** cut the settle wait from `100s` to `10s` (still ~32s for `heads 0x0` + accel retries, so boot is much faster while keeping **Metal 4** active).

---

## 3. Audio (`NMXAudio` vs `SimpleHDA`)

### `NMXAudio 1.0.0` (bundled with NullMoth 3.4.1)
- Kicks `AppleGFXHDA` off `HDAS@1F,3`.
- Logs `hdac0: CODEC at address 2 not responding!` (Intel Display Audio / HDMI).
- Exposes `Realtek ALC235 (Internal Analog)` and `(Left Analog)`.
- **Verified**: 3.5mm headphone jack worked on `Left Analog`, **built-in speakers stayed silent on both** (missing MSI `ALC235` EAPD/amp init).

### `SimpleHDA v1.0.3` (Current — Working for Built-In Audio!)
- Installed with `nmxaudio=0 shdaid=29 shda-lang=en alcdelay=1000 alctcsel=1`.
- Restores `AppleHDA` dynamically via OpenCore (no root volume patch, `NMTrust` preserved).
- Maps `shdaid=29` → `AppleHDA` `LayoutID=7` (`hla63 - Realtek ALC235 for Msi Modern 15 A10M`).
- **Working**: Internal Speakers, Built-in Microphone, Line In.

### Paused Issue: HDMI Monitor Audio (`8086:280B` at HDA `Address 2`)
- `AppleIntelFramebuffer@2` (`G25F2A`) confirms `av-signal-type=<08000000>`, `audio-codec-info=<02010600>`, `audio-selector="dpA1"`, `IODisplayIsHDMISink: TRUE`, and EDID declares LPCM audio.
- Both `hda-gfx="onboard-1"` and `alctcsel=01000000` are injected on **both** `IGPU@2` and `HDEF@1F,3` (`8086:a348`).
- Yet `AppleHDAController`'s `CodecList` only contains `Address 0` (`283902517` = `0x10EC0235`). Address `2` (`8086:280B`) never enumerates (likely timing/power-well order, since `AppleHDAController` probes `HDAS` at `t=17s` while `FB2` initializes HDMI ~40s later, or controller quirk).
- Ideas for future testing:
  - `SimpleHDA` debug log (`-shdadbg`)
  - Checking `8086:a348` device-id / `FakePCIID` / `SSDT-HPET` + IRQ patches
  - Re-testing after full cold power-off from Windows

---

## 4. Built-in Brightness (`corebrightnessd` & `bklt`)

- Confirmed linked: `AppleIntelFramebuffer@0` `IOBacklightHandlerID` (`4294968534`) == `AppleIntelPanelA` ID (`0x1000004d6`).
- Confirmed working in hardware: `IODisplaySetFloatParameter("bklt", 0.25)` visibly dimmed the panel (`100% → 25% → 60% → 100%`, all `kIOReturnSuccess`).
- Unsupported keys (`0xe00002c7`): `brightness`, `linear-brightness`, `usable-linear-brightness`, `brightness-fade`, `commit`.
- `DisplayServicesCanChangeBrightness()` returns `false`.
- `corebrightnessd` fails:
  ```text
  failed to create DSIICDevice
  Failed to create new HID or IIC device for displayID 0x2bc87b40
  Failed to create display module for device ID 734559040
  failed to start container for display ID 734559040
  ```
- Tested and did NOT unlock native Control Center slider on `26.7.4`:
  - `-igfxblt` + `nvrmacpibl=1`
  - `-igfxblr` + `nvrmacpibl=1`
  - `-igfxblt` + `-igfxbls` (see [acidanthera/bugtracker #2560](https://github.com/acidanthera/bugtracker/issues/2560))
  - `-igfxblr` + `enable-backlight-registers-fix = 01000000`
  - Disabling `SSDT-ALS0.aml`
- **Clean working solution**: [**`PanelLight`**](../PanelLight/README.md) — drives `bklt` directly via IOKit with menu-bar slider, HUD, and hotkeys.

---

## 5. Other Notes
- **macOS 26 Online Recovery Error**: `PKDownloadError error 8` occurs in macOS 26 Recovery because the Data RAM disk is ~5 GB while the installer download is ~18 GB. Always use a **full offline USB installer** (32 GB+ USB stick).
- **`NVRM` Boot Guard**: `NVRM` logs `boot guard: start 2 without a display so far (the driver turns itself off after 2)` on muxless laptops because `heads=0`. Monitor `system_profiler SPDisplaysDataType` after upgrades/reboots.
- **Camera**: SunplusIT UVC (`5986:211B`) works out of the box on macOS 26; slightly dull/low-light output is normal without MSI/Windows camera tuning.
