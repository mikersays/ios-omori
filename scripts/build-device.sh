#!/usr/bin/env bash
# Build a signed app of one game for a real iPhone or iPad.
# Usage: scripts/build-device.sh <game> [<device UDID>]
# Pass the UDID for the first build, so that Xcode can register the device with
# your team. Later builds do not need it.
set -euo pipefail
cd "$(dirname "$0")/.."
usage="Usage: scripts/build-device.sh <game> [<device UDID>]"
source scripts/game.sh

for tool in xcodegen xcodebuild; do
  command -v "$tool" >/dev/null || { echo "Install $tool first. See README.md." >&2; exit 1; }
done
if [ ! -f Signing.local.xcconfig ]; then
  echo "Run scripts/configure.sh first to set your Apple team ID." >&2
  exit 1
fi

"$game_dir/scripts/prepare.sh"
xcodegen generate --quiet --spec "$game_dir/project.yml"
log="$game_dir/build/device.log"
mkdir -p "$game_dir/build"
# Xcode does not sign the app again when only bundled files change.
rm -rf "$app"

destination="generic/platform=iOS"
[ $# -lt 2 ] || destination="id=$2"
build=(xcodebuild -quiet -project "$game_dir/$project.xcodeproj" -scheme "$project" -configuration Release
  -destination "$destination" -derivedDataPath "$game_dir/build-device"
  -allowProvisioningUpdates -allowProvisioningDeviceRegistration build)
# Signing needs the login keychain, which only the desktop session has unlocked.
# Over SSH, run the build in that session. This needs sudo.
if [ "$(launchctl managername)" != Aqua ]; then
  build=(sudo launchctl asuser "$(id -u)" sudo -u "$(id -un)" env PATH="$PATH" "${build[@]}")
fi
if ! "${build[@]}" >"$log" 2>&1; then
  grep -E 'error:' "$log" | sort -u >&2 || tail -20 "$log" >&2
  exit 1
fi
codesign --verify --deep --strict "$app"
echo "Built and verified $app"
