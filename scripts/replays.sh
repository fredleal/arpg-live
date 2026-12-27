#!/usr/bin/env bash
# Prints the recordings to draw, one on each line (docs/recordings.md). Run it through `task replay:gif`.
# Usage: scripts/replays.sh           all of them
#        scripts/replays.sh <git ref> those that differ from the ref, and always one whole run, so that the web
#                                     build is still seen to end where the tests do
set -euo pipefail

folder=game/tests/recordings
always="$folder/dungeon_win.json"

if [ -z "${1:-}" ]; then
  ls "$folder"/*.json
  exit
fi

changed=$(git diff --name-only --diff-filter=d "$1" -- "$folder")
# A new hash is a new result, so its recording counts too.
sed -E 's/\.hash$/.json/' <<<"$changed" | { grep '\.json$' || true; } | sort -u - <(echo "$always")
