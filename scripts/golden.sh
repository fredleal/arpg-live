#!/usr/bin/env bash
# Pictures the chosen scenes and compares them with the approved ones (docs/golden.md). Run it through
# `task golden` or `task golden:accept`.
# Usage: scripts/golden.sh check    fails if a picture differs from the approved one
#        scripts/golden.sh accept   the new pictures become the approved ones
set -euo pipefail
shopt -s inherit_errexit

mode="$1"
# Scenes that together show the looks of the game: figures, colors, a dungeon, drops, bars, a menu and the boss.
scenes=(boss characters dungeon floor_2 health_bars looks loot menu_title)
root="$PWD"
out="$root/build/golden"
approved="$root/tools/web/golden"
# shellcheck source=scripts/probe-copy.sh
source "$(dirname "$0")/probe-copy.sh"

[[ "$mode" == check || "$mode" == accept ]] || { echo "Usage: $0 check|accept" >&2; exit 2; }
for scene in "${scenes[@]}"; do
  # The game shows its list of scenes for a name it does not know, so a picture would still be taken.
  [ -f "game/tests/scenes/$scene.tscn" ] || { echo "::error::There is no test scene $scene: change the list in $0" >&2; exit 1; }
done
rm -rf "$out"
mkdir -p "$out/work"
copy_game "$out/work"
build_pictured "$out/work" "$root"
node tools/web/screens.mjs "$out/work/web" game/tests/scenes "$out/full" "" "${scenes[@]}"
node tools/web/golden.mjs shrink "$out/full" "$out/pictures"

if [ "$mode" = accept ]; then
  rm -rf "$approved"
  cp -r "$out/pictures" "$approved"
  git status --short "$approved"
  exit
fi
[ -d "$approved" ] || { echo "::error::There are no approved pictures: run task golden:accept" >&2; exit 1; }
node tools/web/compare.mjs "$approved" "$out/pictures" "$out/changes" full
node tools/web/golden.mjs check "$out/changes/result.json"
