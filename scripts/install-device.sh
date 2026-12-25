#!/usr/bin/env bash
# Install and launch Omori on a paired device. An update keeps the saves.
# Usage: scripts/install-device.sh <device UDID>
# To list your devices, run: xcrun devicectl list devices
set -euo pipefail
cd "$(dirname "$0")/.."
if [ $# -ne 1 ]; then
  echo "Usage: scripts/install-device.sh <device UDID>" >&2
  xcrun devicectl list devices >&2
  exit 1
fi
app=build-device/Build/Products/Release-iphoneos/Omori.app
bundle_id="$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")"
xcrun devicectl device install app --device "$1" "$app"
# A locked device blocks the launch, but the app is already installed.
xcrun devicectl device process launch --device "$1" "$bundle_id" ||
  echo "Installed, but not launched. Unlock the device and open OMORI."
