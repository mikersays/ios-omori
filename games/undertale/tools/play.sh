#!/usr/bin/env bash
# Steer the game in the Simulator. The game stops between calls.
# Start: tools/play.sh <UDID> start [steps per tick]
# Then:  tools/play.sh <UDID> <image.png or -> "right 30" "z 2" "- 20" list ...
# The app records its sound to Documents/sound.f32.
# The app must be installed from build-sim/.
set -euo pipefail
udid="$1"; action="$2"; shift 2
cd "$(dirname "$0")/.."
mkdir -p build
commands="$PWD/build/play-$udid.txt"
bundle_id="$(plutil -extract CFBundleIdentifier raw build-sim/Build/Products/Debug-iphonesimulator/Undertale.app/Info.plist)"
log="$(xcrun simctl get_app_container "$udid" "$bundle_id" data)/Documents/log.txt"
if [ "$action" = start ]; then
  : > "$commands"
  SIMCTL_CHILD_UNDERTALE_RECORD=1 SIMCTL_CHILD_UNDERTALE_PLAY="$commands" SIMCTL_CHILD_UNDERTALE_SPEED="${1:-10}" \
    xcrun simctl launch --terminate-running-process "$udid" "$bundle_id" >/dev/null
  exit 0
fi
before="$(wc -l < "$log")"
printf '%s\n' "$@" state >> "$commands"
target="$(wc -l < "$commands" | tr -d ' ')"
end=$((SECONDS + 50))
until grep -q "^TEST PLAYED $target\$" "$log" || [ $SECONDS -ge $end ]; do perl -e 'select undef, undef, undef, 0.2'; done
tail -n +"$((before + 1))" "$log" | grep -vE '^GL: |^TEST PLAYED|instances$' | cut -c1-200 | sort -u | head -60
[ "$action" = - ] || xcrun simctl io "$udid" screenshot "$action" >/dev/null 2>&1
grep -q "^TEST PLAYED $target\$" "$log"
