#!/usr/bin/env bash
# Install and launch one game on a paired device. An update keeps the saves.
# Usage: scripts/install-device.sh <game> <device UDID>
# To list your devices, run: xcrun devicectl list devices
set -euo pipefail
cd "$(dirname "$0")/.."
usage="Usage: scripts/install-device.sh <game> <device UDID>"
source scripts/game.sh
if [ $# -ne 2 ]; then
  echo "$usage" >&2
  xcrun devicectl list devices >&2
  exit 1
fi
if [ ! -d "$app" ]; then
  echo "Build the game first: scripts/build-device.sh $1 $2" >&2
  exit 1
fi
bundle_id="$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")"
xcrun devicectl device install app --device "$2" "$app"
# A locked device blocks the launch, but the app is already installed.
xcrun devicectl device process launch --device "$2" "$bundle_id" ||
  echo "Installed, but not launched. Unlock the device and open the game."
