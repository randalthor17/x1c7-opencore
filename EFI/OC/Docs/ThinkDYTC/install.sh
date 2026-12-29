#!/bin/zsh
# Reinstall ThinkDYTC for the current user. Run from a copy of this folder.
set -e
H=${0:A:h}
D="$HOME/Library/Application Support/ThinkDYTC"
mkdir -p "$D" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
if [ "$H" != "$D" ]; then cp "$H"/*.c "$H"/*.sh "$H/README.txt" "$H/local.thinkdytc.plist" "$D/"; fi
if command -v clang >/dev/null; then
  clang -O2 -o "$D/thinkdytcd" "$D/thinkdytcd.c" -framework IOKit -framework CoreFoundation
  clang -O2 -o "$D/setvpc" "$D/setvpc.c" -framework IOKit -framework CoreFoundation
elif [ "$H" != "$D" ]; then
  cp "$H/thinkdytcd" "$H/setvpc" "$D/"; chmod +x "$D/thinkdytcd" "$D/setvpc"
fi
sed "s#/Users/[^/]*/#$HOME/#g" "$D/local.thinkdytc.plist" > "$HOME/Library/LaunchAgents/local.thinkdytc.plist"
launchctl bootout gui/$(id -u)/local.thinkdytc 2>/dev/null || true
launchctl bootstrap gui/$(id -u) "$HOME/Library/LaunchAgents/local.thinkdytc.plist"
echo "ThinkDYTC installed and running. Log: ~/Library/Logs/thinkdytc.log"
