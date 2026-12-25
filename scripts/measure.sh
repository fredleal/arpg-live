#!/usr/bin/env bash
# Measures one version of the game into build/metrics.json (docs/metrics.md). Run it through `task measure`,
# which runs `task bench` first.
set -euo pipefail

out="$PWD/build/measure"
game="$out/game"
# shellcheck source=scripts/probe-copy.sh
source "$(dirname "$0")/probe-copy.sh"

# Godot gives a node without an id a random one on every export, which changes the compressed size.
pin_node_ids() {
  local scene
  while read -r scene; do
    awk '/^\[node / && !/ unique_id=/ { sub(/\]$/, " unique_id=" NR "]") } { print }' "$scene" >"$out/scene"
    cp "$out/scene" "$scene"
  done < <(find "$game" -name '*.tscn' -not -path '*/addons/*' -not -path '*/.godot/*')
}

rm -rf "$out" build/metrics.json
mkdir -p "$out"
copy_game "$out"
pin_node_ids

# The game as published from `main`: its size and the time until it starts.
panel "$game" ""
export_web "$game" "$out/published"

# The same game with the probe, and with the developer panel that some test scenes show.
add_probe "$game" tools/measure/probe.gd
panel "$game" 1
export_web "$game" "$out/probed"
fix_fps "$out/probed"

node tools/web/measure.mjs "$out" game/tests/scenes build/bench/result.json build/metrics.json
