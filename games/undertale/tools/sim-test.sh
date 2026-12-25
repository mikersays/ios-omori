#!/usr/bin/env bash
# Replay recorded keys in the Simulator, stop at a frame, and take a screenshot.
# The app must be installed from build-sim/. The input file has Butterscotch's
# format; see engine/tests/ for examples.
# Usage: tools/sim-test.sh <UDID> <inputs.json or -> <stop frame> <image.png> [steps per tick] [data.win] [seconds]
set -euo pipefail
udid="$1"; inputs="$2"; stop="$3"; shot="$4"; speed="${5:-0}"; data="${6:-}"; limit="${7:-60}"
cd "$(dirname "$0")/.."
bundle_id="$(plutil -extract CFBundleIdentifier raw build-sim/Build/Products/Debug-iphonesimulator/Undertale.app/Info.plist)"
log="$(xcrun simctl get_app_container "$udid" "$bundle_id" data)/Documents/log.txt"
rm -f "$log"
[ "$inputs" = - ] || export SIMCTL_CHILD_UNDERTALE_INPUTS="$inputs"
[ -z "$data" ] || export SIMCTL_CHILD_UNDERTALE_DATA="$data"
export SIMCTL_CHILD_UNDERTALE_SPEED="$speed" SIMCTL_CHILD_UNDERTALE_STOP="$stop"
xcrun simctl launch --terminate-running-process "$udid" "$bundle_id" >/dev/null
end=$((SECONDS + limit))
until grep -qE '^TEST DONE|did not load|closed itself' "$log" 2>/dev/null || [ $SECONDS -ge $end ]; do
  perl -e 'select undef, undef, undef, 0.3'
done
xcrun simctl io "$udid" screenshot "$shot" >/dev/null 2>&1
grep -E '^(TEST|app:|error|warn)|Started' "$log" | grep -v 'valid object definition' | cut -c1-200 | sort | uniq -c | head -40
grep -q '^TEST DONE' "$log"
