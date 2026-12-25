#!/usr/bin/env bash
# Measures one version of the game into build/metrics.json (docs/metrics.md). Run it through `task measure`,
# which runs `task bench` first.
set -euo pipefail

out="$PWD/build/measure"
game="$out/game"

# Godot gives a node without an id a random one on every export, which changes the compressed size.
pin_node_ids() {
  local scene
  while read -r scene; do
    awk '/^\[node / && !/ unique_id=/ { sub(/\]$/, " unique_id=" NR "]") } { print }' "$scene" >"$out/scene"
    cp "$out/scene" "$scene"
  done < <(find "$game" -name '*.tscn' -not -path '*/addons/*' -not -path '*/.godot/*')
}

# The same step as every export: the commit, and the developer panel or not (ADR 0018).
panel() { # <DEV_PANEL value>
  env -u GITHUB_EVENT_NAME -u GITHUB_REF DEV_PANEL="$1" task export:panel GAME="$game"
  # The commit changes on every merge and would change the compressed size by a few bytes.
  echo 0000000 >"$game/version.txt"
}

export_web() { # <folder>
  if ! scripts/export-web.sh "$game" "$out/$1" >/dev/null; then
    cat "$out/$1.log" >&2
    echo "The web export for the measurement failed" >&2
    exit 1
  fi
}

rm -rf "$out" build/metrics.json
mkdir -p "$out"
# Only the files of the version, imported from scratch: what earlier commands left in game/ changes the size.
git ls-files -z --cached --others --exclude-standard game |
  while IFS= read -r -d '' file; do [ ! -e "$file" ] || cp --parents "$file" "$out"; done
godot --headless --path "$game" --import >"$out/import.log" 2>&1
pin_node_ids

# The game as published from `main`: its size and the time until it starts.
panel ""
export_web published

# The same game with the probe, and with the developer panel that some test scenes show.
cp tools/measure/probe.gd "$game/measure_probe.gd"
sed -i 's|^\[autoload\]$|[autoload]\n\nMeasureProbe="*res://measure_probe.gd"|' "$game/project.godot"
grep -q '^MeasureProbe=' "$game/project.godot"
panel 1
export_web probed
# One tick per frame, whatever the speed of the machine.
sed -i 's|"args":\[\]|"args":["--fixed-fps","60"]|' "$out/probed/index.html"
grep -q -- '--fixed-fps' "$out/probed/index.html"

node tools/web/measure.mjs "$out" game/tests/scenes build/bench/result.json build/metrics.json
