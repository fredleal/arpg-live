#!/usr/bin/env bash
# Prints the recordings to draw, one on each line (docs/recordings.md). Run it through `task replay:gif`.
# Usage: scripts/replays.sh [git ref] [part]
#   without a ref  all of them
#   with a ref     those that differ from it, and always one whole run, so that the web build is still seen to end
#                  where the tests do
#   with a part    such as `1/2`, every second one from the first, so that CI can share them out. It can be empty.
set -euo pipefail

folder=game/tests/recordings
always="$folder/dungeon_win.json"
part="${2:-1/1}"

if [[ ! "$part" =~ ^([1-9][0-9]*)/([1-9][0-9]*)$ ]] || [ "${part%/*}" -gt "${part#*/}" ]; then
  echo "There is no part $part" >&2
  exit 1
fi

chosen() {
  if [ -z "${1:-}" ]; then
    ls "$folder"/*.json
    return
  fi
  local changed
  changed=$(git diff --name-only --diff-filter=d "$1" -- "$folder") || exit 1
  # A new hash is a new result, so its recording counts too.
  sed -E 's/\.hash$/.json/' <<<"$changed" | { grep '\.json$' || true; } | sort -u - <(echo "$always")
}

chosen "${1:-}" | awk -v part="${part%/*}" -v parts="${part#*/}" 'NR % parts == part % parts'
