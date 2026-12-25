#!/usr/bin/env bash
# Get OMORI ready to build. scripts/build-device.sh runs this before Xcode.
set -euo pipefail
cd "$(dirname "$0")/.."
for tool in node ffmpeg ffprobe; do
  command -v "$tool" >/dev/null || { echo "Install $tool first. See README.md." >&2; exit 1; }
done
[ -f game/key.txt ] || node scripts/prepare-game.mjs
scripts/build-web.sh
