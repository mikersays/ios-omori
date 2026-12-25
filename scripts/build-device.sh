#!/usr/bin/env bash
# Build a signed Omori.app for a real iPhone or iPad into build-device/.
# Usage: scripts/build-device.sh [<device UDID>]
# Pass the UDID for the first build, so that Xcode can register the device with
# your team. Later builds do not need it.
set -euo pipefail
cd "$(dirname "$0")/.."

for tool in node xcodegen ffmpeg ffprobe xcodebuild; do
  command -v "$tool" >/dev/null || { echo "Install $tool first. See README.md." >&2; exit 1; }
done
if [ ! -f Signing.local.xcconfig ]; then
  echo "Run scripts/configure.sh first to set your Apple team ID." >&2
  exit 1
fi

[ -f game/key.txt ] || node scripts/prepare-game.mjs
scripts/build-web.sh
xcodegen generate --quiet
mkdir -p build
app=build-device/Build/Products/Release-iphoneos/Omori.app
# Xcode does not sign the app again when only the bundled web files change.
rm -rf "$app"

destination="generic/platform=iOS"
[ $# -eq 0 ] || destination="id=$1"
build=(xcodebuild -quiet -project Omori.xcodeproj -scheme Omori -configuration Release
  -destination "$destination" -derivedDataPath build-device
  -allowProvisioningUpdates -allowProvisioningDeviceRegistration build)
# Signing needs the login keychain, which only the desktop session has unlocked.
# Over SSH, run the build in that session. This needs sudo.
if [ "$(launchctl managername)" != Aqua ]; then
  build=(sudo launchctl asuser "$(id -u)" sudo -u "$(id -un)" env PATH="$PATH" "${build[@]}")
fi
if ! "${build[@]}" >build/device.log 2>&1; then
  grep -E 'error:' build/device.log | sort -u >&2 || tail -20 build/device.log >&2
  exit 1
fi
codesign --verify --deep --strict "$app"
echo "Built and verified $app"
