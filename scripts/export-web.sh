#!/usr/bin/env bash
# Exports the web build and fails on any error. `task export:web` and `task measure` share it.
# Usage: scripts/export-web.sh <project> <folder>   the log is saved as <folder>.log
set -euo pipefail

project="$1"
# Absolute, because Godot reads a relative path from the project. `realpath -m` is not on macOS.
mkdir -p "$2"
out="$(cd "$2" && pwd)"

# Godot reuses converted scenes and does not repeat their errors.
rm -rf "$project/.godot/exported"
godot --headless --path "$project" --export-release Web "$out/index.html" 2>&1 | tee "$out.log"
# Godot leaves out what it cannot load, such as a missing script, and still exits with 0.
if grep 'ERROR:' "$out.log"; then
  echo 'The web export printed errors' >&2
  exit 1
fi
test -s "$out/index.pck"
