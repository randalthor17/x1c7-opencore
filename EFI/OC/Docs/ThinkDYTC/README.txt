ThinkDYTC - power-source aware ThinkPad DYTC mode switcher (macOS)
==================================================================
Set up 2026-12-28 on ThinkPad X1 Carbon Gen 7 (i5-8265U, SMBIOS MacBookPro15,4).
Needs: YogaSMC.kext (ThinkVPC service). No root needed.

What it does
  AC power      -> DYTCMode "performance" (firmware Desk/MMC: sustains ~3.7 GHz all-core, ~90 C, fan ~4700 RPM)
  Battery power -> DYTCMode "balance"     (~10 W sustained limit)
  Reacts to power-source changes instantly, re-checks every 60 s (covers sleep/wake).
  Pairs with: CPUFriendDataProvider EPP 0x80 (see EFI/OC/CPUFriend-NOTES.txt)
              and macOS Low Power Mode on battery only:
                sudo pmset -c lowpowermode 0
                sudo pmset -b lowpowermode 1

Measured (8-thread stress, AC):
  Balance:     ~2.5 GHz sustained, ~10 W package, ~62 C
  Performance: ~3.7 GHz sustained, ~90 C (brief 97 C peak), fan ~4700 RPM
  Cooling (fan/paste) judged healthy.

Files
  thinkdytcd.c / thinkdytcd   agent (source + x86_64 binary)
  setvpc.c / setvpc           manual tool: ./setvpc DYTCMode performance|balance|quiet
  local.thinkdytc.plist       LaunchAgent
  install.sh                  reinstall on a fresh macOS install
  efidocs.sh                  copies this folder to EFI/OC/Docs/ThinkDYTC

Reinstall (as your user, from a copy of this folder):
  ./install.sh
Build from source manually:
  clang -O2 -o thinkdytcd thinkdytcd.c -framework IOKit -framework CoreFoundation
  clang -O2 -o setvpc setvpc.c -framework IOKit -framework CoreFoundation

Installed locations
  ~/Library/Application Support/ThinkDYTC/   program files
  ~/Library/LaunchAgents/local.thinkdytc.plist
  ~/Library/Logs/thinkdytc.log
Stop:   launchctl bootout gui/$(id -u)/local.thinkdytc
Remove: stop it, delete the plist and the ThinkDYTC folder.
