# Shared by the other scripts. Checks the game name in $1, and sets:
#   game_dir  the port's folder, such as games/omori
#   project   the Xcode project and scheme name, from project.yml
#   app       the path of the signed app
list_games() {
  echo "Games:" >&2
  for file in games/*/project.yml; do echo "  $(basename "$(dirname "$file")")" >&2; done
}
game_dir="games/${1:-}"
if ! [[ "${1:-}" =~ ^[a-z0-9-]+$ ]] || [ ! -f "$game_dir/project.yml" ]; then
  echo "$usage" >&2
  list_games
  exit 1
fi
project="$(awk '/^name:/ { print $2; exit }' "$game_dir/project.yml")"
app="$game_dir/build-device/Build/Products/Release-iphoneos/$project.app"
