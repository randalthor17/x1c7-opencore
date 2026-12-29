#!/usr/bin/env python3
"""Tune EFI/OC/Kexts/CPUFriendDataProvider.kext for MacBookPro15,4 (Mac-53FDB3D8DB8CA971).

Edits the same fields CorpNewt's CPUFriendFriend edits, in place:
  --lfm       Low Frequency Mode, in 100 MHz steps (hex). i5-8265U/8365U: 04 = 400 MHz.
  --epp       HWP Energy Performance Preference (hex). 00 = performance ... FF = max power saving.
              00-3F performance, 40-7F balanced performance,
              80-BF balanced power savings, C0-FF max power savings.
  --perfbias  Energy/performance bias hint, 00 (performance) .. 0F (power saving).
  --mba       on/off: MacBook Air power features (reduced-power video playback,
              optimized screensavers, slideshows, PhotoBooth, visualizers, Xcode).

Run with no arguments to print the current values.
The base data came from a MacBookPro15,4 X1C7 build (seven-of-eleven), close to
Apple's stock values: LFM 08, EPP 80, perf-bias 05, no MBA features.
"""
import argparse
import plistlib
import sys
from pathlib import Path

KEXT = Path(__file__).resolve().parent.parent / "EFI/OC/Kexts/CPUFriendDataProvider.kext/Contents/Info.plist"
EPP_NAME = b"epp".ljust(20, b"\x00")
PB_NAME = b"perf-bias".ljust(20, b"\x00")
MBA_KEYS = ["power_reduced_playback", "thermally_optimized_xcode", "optimized_screensavers",
            "optimized_slideshows", "optimized_photobooth", "optimized_visualizers"]


def hexbyte(s):
    v = int(s, 16)
    if not 0 <= v <= 0xFF:
        raise argparse.ArgumentTypeError("must be 00..FF")
    return v


def field(vec, name):
    i = vec.find(name)
    if i < 0 or vec.find(name, i + 1) >= 0:
        sys.exit(f"field {name.rstrip(bytes(1))!r} not found exactly once")
    return i + len(name)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--lfm", type=hexbyte)
    ap.add_argument("--epp", type=hexbyte)
    ap.add_argument("--perfbias", type=hexbyte)
    ap.add_argument("--mba", choices=["on", "off"])
    a = ap.parse_args()
    if a.perfbias is not None and a.perfbias > 0x0F:
        ap.error("--perfbias must be 00..0F")
    if a.lfm is not None and not 0x04 <= a.lfm <= 0x10:
        ap.error("--lfm outside 04..10 (400-1600 MHz) is not sensible for this CPU")

    info = plistlib.load(open(KEXT, "rb"))
    pers = info["IOKitPersonalities"]["CPUFriendDataProvider"]
    data = plistlib.loads(pers["cf-frequency-data"])
    pp = data["IOPlatformPowerProfile"]

    vecs = []
    for raw in pp["FrequencyVectors"]:
        v = bytearray(raw)
        if a.lfm is not None:
            v[4] = a.lfm
        if a.epp is not None:
            v[field(v, EPP_NAME)] = a.epp
        if a.perfbias is not None:
            v[field(v, PB_NAME)] = a.perfbias
        vecs.append(bytes(v))
    pp["FrequencyVectors"] = vecs
    if a.mba == "on":
        for k in MBA_KEYS:
            pp[k] = True
    elif a.mba == "off":
        for k in MBA_KEYS:
            pp.pop(k, None)

    changed = any(x is not None for x in (a.lfm, a.epp, a.perfbias, a.mba))
    if changed:
        pers["cf-frequency-data"] = plistlib.dumps(data, fmt=plistlib.FMT_XML)
        plistlib.dump(info, open(KEXT, "wb"))

    v = vecs[0]
    print(f"LFM       {v[4]:02X} ({v[4] * 100} MHz)")
    print(f"EPP       {v[field(v, EPP_NAME)]:02X}")
    print(f"perf-bias {v[field(v, PB_NAME)]:02X}")
    print(f"MBA       {'on' if all(pp.get(k) for k in MBA_KEYS) else 'off'}")
    print(f"vectors   {len(vecs)}" + ("  (written)" if changed else ""))


if __name__ == "__main__":
    main()
