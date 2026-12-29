# OpenCore EFI for ThinkPad X1 Carbon Gen 7 (20QD / 20QE)

A working, daily-driven OpenCore 1.0.8 EFI for the 8th-gen (Whiskey Lake) X1 Carbon Gen 7, running
**macOS Sonoma 14.8** next to **NixOS** (systemd-boot) on the same internal disk.

| | |
| --- | --- |
| CPU | Intel Core i5-8265U (Whiskey Lake-U) |
| iGPU | Intel UHD 620 (`8086:3EA0`), faked as `3E9B` |
| Audio | Realtek ALC285 on Cannon Point-LP HDA (`8086:9DC8`), 4 speakers (2 tweeters + 2 woofers) |
| Wi-Fi / BT | Intel Wireless-AC 9560 CNVi (`8086:9DF0`) / Intel BT `8087:0AAA` |
| Input | Synaptics RMI4 trackpad + TrackPoint over SMBus, PS/2 keyboard |
| Thunderbolt | Intel JHL6540 Alpine Ridge 4C (`8086:15D2` / USB `15D4`) |
| SMBIOS | `MacBookPro15,4` |
| OpenCore | 1.0.8 RELEASE, OpenCanopy GUI picker |

Not for the 10th-gen X1C7 (20R1 / 20R2, Comet Lake): different iGPU, Wi-Fi and USB.

> **Before using this EFI, generate your own SMBIOS** ([below](#smbios-serials)). The committed
> `config.plist` has placeholder serials (`W00000000001`, `M0000000000000001`, zero UUID,
> ROM `112233445566`) and will not activate iCloud/iMessage until you replace them.

## Status

| Feature | Status | Notes |
| --- | --- | --- |
| iGPU acceleration, backlight, brightness keys | Works | WhateverGreen, SSDT-PNLF, BrightnessKeys |
| HDMI / USB-C DisplayPort | Works | Framebuffer connector patches |
| Speakers (all 4) | Works | Custom AppleALC build, layout 72, see [Audio](#audio) |
| Headphone jack, headset mic | Works | Speakers mute when headphones are plugged in |
| Internal microphones | **No** | 4 DMICs on the Intel DSP (SOF), which macOS has no driver for |
| Wi-Fi | Works | AirportItlwm (Sonoma build). Comes up about a minute after boot |
| Bluetooth | Works | Intel BT kexts + NVRAM keys, see [Bluetooth](#bluetooth) |
| Keyboard, TrackPoint, trackpad gestures | Works | VoodooPS2 + VoodooRMI over SMBus |
| ThinkPad hotkeys, fan, sensors, kbd backlight | Works | YogaSMC |
| USB-A, USB-C (USB 2/3), Thunderbolt USB | Works | USBMap.kext |
| Battery, charging status | Works | ECEnabler + SMCBatteryManager. macOS shows ~3–4 % more than the raw value |
| CPU power management, turbo | Works | SSDT-PLUG, CPUFriend tuning, optional ThinkDYTC agent |
| Sleep (S3) | Works | Wake with power button or lid. No instant wake (SSDT-GPRW) |
| Keyboard / touchpad wake from S3 | **No** | Firmware limitation; same on Linux |
| Hibernation (hibernatemode 3) | Works | RTCMemoryFixup + HibernationFixup chain, see [Hibernation](#hibernation) |
| Webcam | Works | |
| NixOS from the OpenCore picker | Works | Shown as "NixOS" with its logo |
| Fingerprint reader, NFC, WWAN | Not used | |

## Repository layout

| Path | What |
| --- | --- |
| `EFI/OC/` | The complete, ready-to-use OpenCore folder (kexts, drivers, ACPI, theme, config). |
| `EFI/BOOT/BOOTx64.efi` | OpenCore's fallback loader, for booting from a USB stick. Not used on the internal disk (see [Installing](#installing)). |
| `ACPI-src/*.dsl` | Sources of the SSDTs in `EFI/OC/ACPI`. Compile with `iasl` if you change one. |
| `extras/systemd-boot/` | Two text files that make the OpenCore picker show systemd-boot as "NixOS" with the NixOS icon. |
| `tools/cpufriend.py` | Changes the CPU power tuning in `CPUFriendDataProvider.kext`. |
| `EFI/OC/CPUFriend-NOTES.txt` | Why the CPUFriend data is what it is, and how to revert. |
| `EFI/OC/Docs/ThinkDYTC/` | Optional macOS agent: DYTC "performance" on AC, "balance" on battery. |

## BIOS settings

Press F1 at power-on.

| Menu | Setting | Value | Why |
| --- | --- | --- | --- |
| Config > Power | Sleep State | **Linux** | Real S3. The "Windows" option is Modern Standby (s2idle), which macOS cannot sleep with. |
| Config > USB | UEFI BIOS Support | On | |
| Config > Thunderbolt 3 | Thunderbolt BIOS Assist Mode | Your choice | On reduces s2idle wakeups on Linux; macOS works either way. |
| Config > Thunderbolt 3 | Security Level | No Security | |
| Security > Secure Boot | Secure Boot | Off | OpenCore is not signed. |
| Security > Security Chip | Security Chip | Off | Intel PTT is not usable by macOS. |
| Security > Virtualization | Kernel DMA Protection | Off | Recommended; the config also sets `DisableIoMapper`. |

## Installing

### Internal disk, alongside NixOS / systemd-boot (how this EFI is used)

The internal ESP is the one NixOS mounts as `/boot`. It already holds systemd-boot (`EFI/systemd`,
`EFI/BOOT/BOOTX64.EFI`, `EFI/nixos`, `EFI/Linux`, `loader/`). OpenCore lives next to it and
touches none of it.

1. Copy `EFI/OC` to `EFI/OC` on the ESP. **Do not** copy `EFI/BOOT`: on the internal disk that
   folder belongs to systemd-boot.
2. Put in your own SMBIOS ([below](#smbios-serials)).
3. Copy `extras/systemd-boot/.contentDetails` and `.contentFlavour` into `EFI/systemd/` on the ESP
   (and into `EFI/BOOT/` if you want the fallback entry named too). OpenCore reads them to label
   the entry "NixOS" and pick `NixOS.icns` from the theme. NixOS rebuilds do not remove them.
4. Create a firmware boot entry for OpenCore **from Linux**. macOS cannot do it, because
   `RequestBootVarRouting` redirects macOS's boot-variable writes into OpenCore's own namespace:

   ```sh
   sudo efibootmgr --create --disk /dev/nvme0n1 --part 1 --label "OpenCore" --loader '\EFI\OC\OpenCore.efi'
   ```

   After the first boot, `LauncherOption Full` keeps the OpenCore entry first in the firmware
   boot order, even after a NixOS update re-registers systemd-boot.

### USB stick (installer or rescue)

Copy both `EFI/OC` and `EFI/BOOT` to the root of a FAT32 partition on the stick.

## SMBIOS serials

Generate a `MacBookPro15,4` serial set with `macserial` (in the OpenCore release under
`Utilities/macserial`) or GenSMBIOS, then write it into the config:

```sh
./macserial -m MacBookPro15,4 -n 1          # prints: Serial | Board serial (MLB)
P=EFI/OC/config.plist
plutil -replace PlatformInfo.Generic.SystemSerialNumber -string 'YOUR_SERIAL' "$P"
plutil -replace PlatformInfo.Generic.MLB               -string 'YOUR_MLB'    "$P"
plutil -replace PlatformInfo.Generic.SystemUUID        -string "$(uuidgen)"  "$P"
plutil -replace PlatformInfo.Generic.ROM -data "$(printf '%s' 'AABBCCDDEEFF' | xxd -r -p | base64)" "$P"   # en0's MAC, no colons
```

The serial must show as **invalid** at <https://checkcoverage.apple.com>. Never commit your real
values; `.gitignore` ignores `smbios.env` if you keep them in one.

## config.plist, section by section

### ACPI

| SSDT | Purpose |
| --- | --- |
| `SSDT-PLUG-DRTNIA` | `plugin-type=1` on the first CPU thread: XCPM power management. |
| `SSDT-AWAC` | Cannon Point: disables the AWAC clock so macOS uses the legacy RTC. |
| `SSDT-USBX` | USB port power properties (the EC is already named `EC`). |
| `SSDT-PNLF` | Backlight device for WhateverGreen (`_UID 0x13`, Coffee Lake). |
| `SSDT-XOSI` | Makes the DSDT's `_OSI` checks see Windows, which enables I2C, thermal and USB-C paths. |
| `SSDT-ECRW` | EC read/write helpers used by YogaSMC. |
| `SSDT-THINK` | YogaSMC ThinkPad helpers: DYTC, LEDs, EC sensors. |
| `SSDT-GPRW` | Stops the instant wake from sleep on macOS (GPE `0x6D` / `0x0D`, the USB device controller). |

| Patch | Find → Replace | Why |
| --- | --- | --- |
| `_OSI` → `XOSI` | `5F4F5349` → `584F5349` | Pairs with SSDT-XOSI. |
| `GPRW` → `YPRW` | `4750525702` → `5950525702` (DSDT) | Pairs with SSDT-GPRW, which defines a new `GPRW` that blocks the two GPEs on macOS and calls `\YPRW` (the original) otherwise. |

> **Why `YPRW` and not the usual `XPRW`:** this DSDT already contains a method named `XPRW`
> (0 arguments, in the Thunderbolt code). Renaming `GPRW` to `XPRW` collides with it. macOS
> tolerates that, but Linux then fails every `_PRW` (`AE_ALREADY_EXISTS`, ~50 "_PRW evaluation
> failed" errors) and ends up with no wake devices. OpenCore applies its ACPI patches to every OS
> it boots, so this matters for NixOS too.

### Booter

`AvoidRuntimeDefrag`, `DevirtualiseMmio`, `EnableSafeModeSlide`, `EnableWriteUnprotector`,
`FixupAppleEfiImages`, `ProvideCustomSlide`, `SetupVirtualMap`, `SyncRuntimePermissions` are on;
`RebuildAppleMemoryMap` and `AllowRelocationBlock` are off. This combination (with the reserved
memory entry below) is what lets the system **resume from hibernation**: with
`RebuildAppleMemoryMap` on, or `AllowRelocationBlock` on, the hibernation image loads but resume
hangs after `ExitBootServices`.

### DeviceProperties

`PciRoot(0x0)/Pci(0x2,0x0)` (iGPU):

- `AAPL,ig-platform-id` `0x3E9B0000` and `device-id` `0x3E9B`: Coffee Lake laptop framebuffer.
- `framebuffer-stolenmem` 19 MB, `framebuffer-fbmem` 9 MB: the BIOS DVMT preallocation is small.
- `framebuffer-con0/1/2-*`: eDP plus two DP/HDMI ports (HDMI and USB-C DisplayPort).
- `enable-hdmi20`, `enable-backlight-registers-fix`: HDMI 2.0 and smooth backlight.

`PciRoot(0x0)/Pci(0x1F,0x3)` (HDA): `layout-id` 72, `alc-pin-mirror` `<14 17 01>`,
`alc-dac-mirror` `<02 03>`. See [Audio](#audio).

### Kernel

Kexts, in load order:

| Kext | Version | Purpose |
| --- | --- | --- |
| Lilu | 1.7.2 | Patching framework for the plugins below |
| RTCMemoryFixup | 1.0.7 | Blocks macOS writes to CMOS `0x80`–`0xAB` (hibernation, see below) |
| HibernationFixup | 1.5.4 | Stores the hibernation key in NVRAM, auto-hibernate |
| VirtualSMC | 1.3.8 | SMC emulation |
| WhateverGreen | 1.7.1 | UHD 620, backlight, HDMI, eDP link-rate fix |
| AppleALC | 1.9.9 + patch | Audio. **Custom build**, see [Audio](#audio) |
| ECEnabler | 1.0.6 | Lets battery code read EC fields wider than 8 bits |
| SMCBatteryManager | 1.3.8 | Battery status |
| SMCProcessor | 1.3.8 | CPU temperature |
| CPUFriend + CPUFriendDataProvider | 1.3.0 / 1.0.0 | CPU frequency/EPP tuning (see `CPUFriend-NOTES.txt`) |
| NVMeFix | 1.1.3 | NVMe power management (APST) |
| RestrictEvents | 1.1.6 | `revpatch=sbvmm`: OTA updates with SecureBootModel Disabled |
| USBMap | 1.0 | Port map, see [USB](#usb) |
| IntelMausi | 1.0.8 | I219 Ethernet via the ThinkPad Ethernet extension adapter |
| AirportItlwm | 2.3.0 | Intel AC 9560 Wi-Fi (Sonoma 14.4+ build) |
| BlueToolFixup, IntelBluetoothFirmware, IntelBTPatcher | 2.7.2 / 2.4.0 / 2.4.0 | Intel Bluetooth |
| VoodooPS2Controller (+ Keyboard, Mouse, Trackpad) | 2.3.7 | Keyboard; trackpad/TrackPoint fallback that hands over to RMI |
| VoodooRMI (+ RMISMBus, VoodooInput) | 1.4.3 | Synaptics RMI4 trackpad and TrackPoint over SMBus, gestures |
| VoodooSMBus | 3.0 | SMBus transport for VoodooRMI |
| VoodooI2C (+ GPIO, Services), VoodooI2CHID | 2.9.1 | Touchscreen models only |
| YogaSMC | 1.5.3 | ThinkPad hotkeys, fan, sensors, keyboard backlight, DYTC |
| BrightnessKeys | 1.0.3 | Fn brightness keys |

The duplicate `VoodooInput` plugins inside VoodooPS2 and VoodooI2C are disabled; VoodooRMI's
copy is used.

Quirks: `AppleXcpmCfgLock` (CFG Lock cannot be turned off in this BIOS), `DisableIoMapper`
(VT-d), `DisableLinkeditJettison` (Lilu), `PanicNoKextDump`, `PowerTimeoutKernelPanic`.

### Misc

- **Boot:** `PickerMode External` with OpenCanopy and the Acidanthera themes, `PickerAttributes`
  145 (volume icons, flavour icons, pointer). `HideAuxiliary` (press Space for Recovery, Reset
  NVRAM and the UEFI Shell). `Timeout` 5. `HibernateMode NVRAM`. `LauncherOption Full`.
  `BlessOverride \EFI\systemd\systemd-bootx64.efi` so systemd-boot always appears.
- **Debug:** release mode: `Target 0`, no `AppleDebug`/`ApplePanic`, no verbose boot.
- **Security:** `SecureBootModel Disabled`, `Vault Optional`, `ScanPolicy 0`, `DmgLoading Signed`.
- `EFI/OC/.contentVisibility` (`Disabled`) hides OpenCore's own entry from its picker.

### NVRAM

`boot-args`:

| Arg | Why |
| --- | --- |
| `revpatch=sbvmm` | RestrictEvents: lets Software Update offer OTA updates. |
| `-igfxmlr` | WhateverGreen: eDP maximum link rate fix (black built-in screen otherwise). |
| `rtcfx_exclude=80-AB` | RTCMemoryFixup: keep macOS out of the CMOS range the Lenovo BIOS checksums. |
| `hbfx-ahbm=1` | HibernationFixup auto-hibernate: macOS's own standby never scheduled its RTC wake here. |

Also `csr-active-config` `00000000` (SIP on), `prev-lang:kbd` en-US, and the two Bluetooth keys
below.

### UEFI

Drivers: `OpenRuntime`, `HfsPlus` (installer USB), `ResetNvramEntry`, `OpenCanopy`.
Quirks: `RequestBootVarRouting`, `ReleaseUsbOwnership`, `EnableVectorAcceleration`.
`ReservedMemory`: `0x8B000`, 4 KiB, RuntimeCode, from OpenCore's sample for the ThinkPad T490;
without it the screen stays black when resuming from hibernation.

## Audio

The ALC285 drives two speaker pairs: tweeters on pin `0x14` (reachable only from DAC `0x02`) and
woofers on pin `0x17`. **The woofers only produce sound from DAC `0x03`**, which is also how Linux
drives them (`alc285_fixup_thinkpad_x1_gen7`). Upstream AppleALC has no X1C7 layout: layout 71
(made for an HP Spectre) exposes the woofers as a separate, unused output device, and every layout
that puts both speaker pins in one AppleHDA output path stutters.

The shipped `AppleALC.kext` is built from
[randalthor17/AppleALC](https://github.com/randalthor17/AppleALC) (one commit on top of upstream
`ff01db2`) and adds:

- **Layout 72**: layout 71 without its woofer device. Headphones and tweeters share DAC `0x02`,
  leaving DAC `0x03` free.
- **`alc-pin-mirror`** `<src dst conn>`: every pin-control and power command AppleHDA sends to
  `src` is repeated on `dst`; when the output is enabled, `dst` is first powered up, set to
  connection `conn` and unmuted.
- **`alc-dac-mirror`** `<src dst>`: every stream, format, amp and power command sent to DAC `src`
  is repeated on DAC `dst`.

Both hook `AppleHDAController::executeCodecCommand`. With `<14 17 01>` and `<02 03>` the woofers
play the same stream as the tweeters, follow the volume (macOS scales the stream digitally), go
silent when headphones are plugged in, and survive sleep and wake.

> If you replace AppleALC with an upstream release, layout 72 and the mirror properties disappear
> and the woofers go silent. Use `layout-id` 71 (`RwAAAA==`) with upstream builds.

The internal microphones are digital mics on the PCH's DSP, not on the codec, so macOS cannot use
them. Use a headset on the combo jack, or a USB or Bluetooth mic.

## Bluetooth

Intel CNVi Bluetooth is loaded by `IntelBluetoothFirmware` + `IntelBTPatcher` + `BlueToolFixup`.
The NVRAM keys `bluetoothInternalControllerInfo` (all zeros) and `bluetoothExternalDongleFailed`
(`00`) make macOS treat it as the built-in controller instead of an external USB dongle. They are
also listed under `NVRAM > Delete`, so OpenCore rewrites them at every boot.

## Hibernation

`hibernatemode 3` with standby after 3 h (above 50 % battery) or 24 h:

```sh
sudo pmset -a hibernatemode 3 standby 1 standbydelaylow 10800 standbydelayhigh 86400 highstandbythreshold 50
```

The chain that makes it work on this ThinkPad:

1. **RTCMemoryFixup** with `rtcfx_exclude=80-AB`: macOS writes hibernation data into CMOS and the
   Lenovo BIOS then reports a CMOS checksum error at the next boot.
2. **HibernationFixup** with `HibernateMode NVRAM` stores the key in NVRAM instead, and
   `hbfx-ahbm=1` triggers the standby-to-hibernate transition.
3. **SSDT-GPRW** stops the instant wake from XDCI.
4. The Booter quirks and the `ReservedMemory` entry above make the resume finish.

## USB

`USBMap.kext` maps both XHCI controllers for `MacBookPro15,4` (and `15,2`):

| Controller | Ports |
| --- | --- |
| PCH XHC (`9DED`) | HS02 USB-C left rear (charging port, USB 2 lane), HS03 USB-A right, HS04 USB-A left, HS05 USB-C left front (USB 2 lane), HS08 webcam, HS10 Bluetooth, SS01–SS04 USB-A USB 3 lanes |
| Thunderbolt XHC (`15D4`) | SS01 / SS02: USB 3 lanes of the two USB-C ports |

USB 2 devices on the USB-C ports (phones, USB-C DACs/IEMs) enumerate on the PCH's HS02/HS05.

## CPU power

`CPUFriendDataProvider` uses Apple's `MacBookPro15,3` frequency vectors with LFM lowered to
400 MHz and EPP `0x80` (Apple's value; the earlier `0xC0` capped all-core clocks at ~1.9 GHz). See
`EFI/OC/CPUFriend-NOTES.txt`. Recommended power plan:

```sh
sudo pmset -c lowpowermode 0   # AC: full turbo
sudo pmset -b lowpowermode 1   # battery: Low Power Mode
```

`EFI/OC/Docs/ThinkDYTC/` is an optional LaunchAgent (needs YogaSMC) that switches the firmware's
DYTC mode to "performance" on AC and "balance" on battery. Install with its `install.sh`.

Edit the CPUFriend data with `tools/cpufriend.py` (`--lfm`, `--epp`, `--perfbias`, `--mba`).

## Known issues

- **"Your computer was shut down because of a problem" after a restart:** launchd writes a
  `shutdown_stall` report when services take more than 2 s to exit (FAT-volume FSKit helpers,
  Apple account services waiting on Wi-Fi). It is harmless. Clear the reports in Console once and
  the message stops.
- **Wi-Fi connects about a minute after boot** (AirportItlwm).
- **Battery percentage** reads 3–4 points higher in macOS than the battery's own value.
- **No keyboard/touchpad wake from S3.** Lenovo's firmware wakes from S3 only on the power button
  and lid. The BIOS "Windows" sleep state (s2idle) allows it on Linux, but macOS needs S3.
- **NixOS crackling in headphones:** the ArchWiki fix is
  `hda-verb /dev/snd/hwC0D0 0x1d SET_PIN_WIDGET_CONTROL 0x0`.

## Credits

Acidanthera (OpenCore, Lilu, AppleALC, WhateverGreen, VirtualSMC and friends), OpenIntelWireless
(AirportItlwm, IntelBluetoothFirmware), VoodooI2C / VoodooRMI / VoodooSMBus authors, zhen-zen
(YogaSMC), 1Revenger1 (ECEnabler), the Dortania guides, and the X1C7 hackintosh repositories by
tylernguyen and aidanchandra.
