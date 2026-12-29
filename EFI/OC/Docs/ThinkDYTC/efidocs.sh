#!/bin/zsh
set -e
D="$HOME/Library/Application Support/ThinkDYTC"
echo "Enter your Mac password to copy the ThinkDYTC docs onto the EFI:"
sudo -v
[ -d /Volumes/BOOT/EFI/OC ] || sudo diskutil mount disk0s1
T=/Volumes/BOOT/EFI/OC/Docs/ThinkDYTC
sudo mkdir -p "$T"
sudo cp -R "$D/." "$T/"
grep -q ThinkDYTC /Volumes/BOOT/EFI/OC/CPUFriend-NOTES.txt || printf '\nCompanion: DYTC auto-switcher (Performance on AC, Balance on battery)\n  documented in EFI/OC/Docs/ThinkDYTC/README.txt\n' | sudo tee -a /Volumes/BOOT/EFI/OC/CPUFriend-NOTES.txt >/dev/null
diff -r "$D" "$T" && echo "Copied and verified:" && ls -la "$T"
echo EFIDOCS_DONE
