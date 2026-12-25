#!/usr/bin/env bash
# Run a page script in the Simulator and print its TEST lines.
# The app must come from build-sim/, because the script reads its bundle ID there.
# Usage: tools/sim-test.sh <Simulator UDID> <script.js> <screenshot.png> [seconds]
set -euo pipefail
udid="$1"; script="$2"; shot="$3"; limit="${4:-60}"
here="$(cd "$(dirname "$0")" && pwd)"
joined="$(mktemp -t omori-test)"
cat "$here/lib.js" "$script" > "$joined"
bundle_id="$(plutil -extract CFBundleIdentifier raw "$here/../build-sim/Build/Products/Debug-iphonesimulator/Omori.app/Info.plist")"
log="$(xcrun simctl get_app_container "$udid" "$bundle_id" data)/Documents/log.txt"
rm -f "$log"
SIMCTL_CHILD_OMORI_TEST="$joined" xcrun simctl launch --terminate-running-process "$udid" "$bundle_id" >/dev/null
end=$((SECONDS + limit))
until grep -q '^TEST DONE' "$log" 2>/dev/null || [ $SECONDS -ge $end ]; do perl -e 'select undef,undef,undef,0.3'; done
xcrun simctl io "$udid" screenshot "$shot" >/dev/null 2>&1
grep -E 'TEST|^error|^warn|404|bridge:|app:' "$log" | cut -c1-300 | head -60
rm -f "$joined"
grep -q '^TEST DONE' "$log" && ! grep -q 'TEST FAILED' "$log"
