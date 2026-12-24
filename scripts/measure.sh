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

# Godot leaves out what it cannot load and still exits with 0, so the log is checked too.
export_web() { # <folder>
  mkdir -p "$out/$1"
  if ! godot --headless --path "$game" --export-release Web "$out/$1/index.html" >"$out/$1.log" 2>&1 ||
    grep -q 'ERROR:' "$out/$1.log" || [ ! -s "$out/$1/index.pck" ]; then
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
git rev-parse --short HEAD >"$game/version.txt"
pin_node_ids

# The game as published from `main`: its size and the time until it starts.
export_web published

# The same game with the probe, and with the developer panel that some test scenes show.
cp tools/measure/probe.gd "$game/measure_probe.gd"
sed -i 's|^\[autoload\]$|[autoload]\n\nMeasureProbe="*res://measure_probe.gd"|' "$game/project.godot"
grep -q '^MeasureProbe=' "$game/project.godot"
touch "$game/developer_panel.flag"
export_web probed
# One tick per frame, whatever the speed of the machine.
sed -i 's|"args":\[\]|"args":["--fixed-fps","60"]|' "$out/probed/index.html"
grep -q -- '--fixed-fps' "$out/probed/index.html"

node tools/web/measure.mjs "$out" game/tests/scenes build/bench/result.json build/metrics.json
