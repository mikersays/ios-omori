#!/usr/bin/env bash
# Get Undertale ready to build. scripts/build-device.sh runs this before Xcode.
# If Undertale is in another Steam library, such as an external drive, set
# STEAM_LIBRARY to the folder that contains steamapps/.
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/fetch-engine.sh
[ -f game/ready ] && exit 0

library="${STEAM_LIBRARY:-$HOME/Library/Application Support/Steam}"
manifest="$library/steamapps/appmanifest_391540.acf"
if [ ! -f "$manifest" ]; then
  echo "Undertale is not in this Steam library. Install it in Steam, or set STEAM_LIBRARY." >&2
  exit 1
fi
if ! grep -qE '"StateFlags"[[:space:]]+"4"' "$manifest"; then
  echo "Steam has not finished the Undertale download." >&2
  exit 1
fi
data="$(find "$library/steamapps/common/Undertale" \( -name game.ios -o -name data.win \) -print -quit)"
if [ -z "$data" ]; then
  echo "The Undertale install has no game data file." >&2
  exit 1
fi
# Copy only the data and the media, not the program. The Steam copy stays as it is.
rm -rf game
mkdir -p game
rsync -a --include='*/' --include='game.ios' --include='data.win' --include='*.ogg' \
  --include='*.dat' --include='*.ini' --include='*.json' --include='*.txt' --exclude='*' \
  --prune-empty-dirs "$(dirname "$data")/" game/
[ -f game/data.win ] || mv game/game.ios game/data.win
touch game/ready
echo "Game files are ready in game/."
