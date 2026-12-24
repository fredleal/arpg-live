#!/usr/bin/env bash
# Measures the time per tick of the simulation (docs/metrics.md). With a git ref, it measures that
# version and the current one in turns. Run it through `task bench`.
# Usage: scripts/bench.sh [base-ref]
set -euo pipefail

ROUNDS=7
base="${1:-}"
out="$PWD/build/bench"

# Godot does not exit with an error after a script error, so the log is checked too.
bench() { # <project> <log> <arguments of bench.gd>...
  local project="$1" log="$2"
  shift 2
  if ! godot --headless --path "$project" -s res://features/bench/bench.gd -- "$@" >"$log" 2>&1 ||
    grep -q 'SCRIPT ERROR' "$log"; then
    cat "$log" >&2
    echo "The benchmark failed in $project" >&2
    exit 1
  fi
}

# A copy of the base version with the current benchmark, so that only the game differs.
prepare_base() {
  local commit
  if ! commit=$(git rev-parse --verify --quiet "$base^{commit}"); then
    echo "Unknown git ref: $base" >&2
    exit 1
  fi
  echo "base     $base (${commit:0:12})"
  mkdir -p "$out/base"
  git archive "$commit" game | tar x -C "$out/base"
  rm -rf "$out/base/game/features/bench"
  cp -r game/features/bench "$out/base/game/features/bench"
  # Shared with the developer panel. A base older than this file needs it too.
  cp game/core/stats.gd "$out/base/game/core/"
  godot --headless --path "$out/base/game" --import >"$out/base/import.log" 2>&1
}

rm -rf "$out"
mkdir -p "$out"
[ -z "$base" ] || prepare_base

for round in $(seq "$ROUNDS"); do
  versions=(current)
  # Who goes first changes every round, so that a machine that slows down does not favour one.
  if [ -n "$base" ]; then
    if ((round % 2)); then versions=(base current); else versions=(current base); fi
  fi
  for version in "${versions[@]}"; do
    project=game
    [ "$version" = current ] || project="$out/base/game"
    bench "$project" "$out/log.txt" round "$out/$version-$round.json"
  done
done

bench game "$out/log.txt" report "$out"
# The first line is the banner of the engine.
grep -v '^Godot Engine' "$out/log.txt" | sed '/^$/d'
echo "Saved $out/result.json"
