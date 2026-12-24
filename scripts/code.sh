#!/usr/bin/env bash
# Keeps the game code small and the simulation free of the engine (AGENTS.md, ADR 0015).
# Usage: scripts/code.sh map [game-dir]     what each class does and its public functions
#        scripts/code.sh check [game-dir]   fails on long functions and on engine use in <game-dir>/sim
set -euo pipefail
# Without this, an error inside $(...) would pass as "no problems".
shopt -s inherit_errexit

MAX_FUNCTION_LINES=25
action="${1:-}"
game="${2:-game}"

scripts() {
  find "$1" -name '*.gd' -not -path '*/addons/*' -not -path '*/.godot/*' 2>/dev/null | sort
}

map() {
  local file
  while read -r file; do
    awk -v file="$file" '
      /^class_name / { name = " " $2 }
      # The first comment block of the file describes it.
      /^## / && !described { about = about " " substr($0, 4); next }
      about != "" { described = 1 }
      /^(static )?func [^_]/ { sub(/:$/, ""); functions = functions "\n  " $0 }
      END { print file name (about == "" ? "" : " -" about) functions }' "$file"
  done < <(scripts "$game" | grep -v "^$game/tests/")
}

# Counts the lines of a body without blank lines and comments, also for functions of inner classes.
long_functions() {
  local file
  while read -r file; do
    awk -v file="$file" -v max="$MAX_FUNCTION_LINES" '
      function report() { if (name != "" && size > max) print file ":" start ": " name " has " size " lines, the limit is " max; name = "" }
      { match($0, /^[ \t]*/); depth = RLENGTH }
      # A signature split over several lines is not part of the body.
      signature { signature = !/:[ \t]*(#.*)?$/; next }
      /^[ \t]*(#|$)/ { next }
      depth <= indent { report() }
      /^[ \t]*(static )?func [A-Za-z_]/ && name == "" {
        name = $0; sub(/^[ \t]*(static )?func /, "", name); sub(/\(.*/, "()", name)
        start = NR; size = 0; indent = depth; signature = !/:[ \t]*(#.*)?$/; next
      }
      name != "" { size++ }
      END { report() }' "$file"
  done < <(scripts "$game")
}

# The only engine types allowed in the simulation: plain values and data. Everything else is refused, so a
# class nobody thought of (a timer, a label, a file) is refused too.
VALUE_TYPES='RefCounted|Resource|String|StringName|Array|Dictionary|Packed[A-Za-z0-9]+Array|Vector[234]i?|Rect2i?|Color|Callable|Variant'
# Functions that reach a scene, a file or a random seed, or whose last digits can differ between platforms.
ENGINE_CALLS='get_tree|get_node|get_parent|add_child|load|preload|await|sin|cos|tan|asin|acos|atan|atan2|sinh|cosh|tanh|angle|angle_to|angle_to_point|angle_difference|lerp_angle|rotate_toward|rotated|from_angle|slerp|pow|exp|log|ease|randi|randf|randfn|randi_range|randf_range|randomize|pick_random|shuffle'

engine_use() {
  local file own allowed code found
  # Classes, enums and constants declared in the simulation itself.
  own=$(scripts "$game/sim" | xargs -r sed -nE 's/^\t*(class_name|class|enum|const) ([A-Za-z0-9_]+).*/|\2/p' | sort -u | tr -d '\n')
  while read -r file; do
    allowed="$VALUE_TYPES$own"
    # Comments and the text inside quotes do not count.
    code=$(sed -E 's/"[^"]*"/""/g; s/#.*//' "$file")
    # Random numbers come only from the seeded generator inside `Rng`.
    if [ "$file" = "$game/sim/rng.gd" ]; then
      allowed="$allowed|RandomNumberGenerator"
      code=$(sed -E 's/_generator\.(randi|randf|randfn|randi_range|randf_range)\(//g' <<<"$code")
    fi
    # grep exits with 1 when it finds nothing, and with 2 on an error.
    found=$(
      { grep -noE '(^|[^.A-Za-z0-9_])[A-Z][A-Z0-9]*[a-z][A-Za-z0-9]*' <<<"$code" || [ $? -eq 1 ]; } |
        sed -E 's/:[^A-Za-z]/:/' | { grep -vE ":($allowed)\$" || [ $? -eq 1 ]; }
      { grep -noE "(^|[^A-Za-z0-9_])(($ENGINE_CALLS) ?\(|await |OS\.|IP\.|signal |@onready|\\\$[A-Za-z\"]|\*\*)" <<<"$code" || [ $? -eq 1 ]; }
    )
    [ -z "$found" ] || sed -E "s|^([0-9]+):[^A-Za-z@\$*]?(.*)|$file:\1: the simulation cannot use \2|" <<<"$found"
  done < <(scripts "$game/sim")
}

check() {
  local problems
  problems=$(long_functions; engine_use)
  if [ -n "$problems" ]; then
    echo "$problems" >&2
    exit 1
  fi
  echo "Code organization: no problems found"
}

case "$action" in
  map) map ;;
  check) check ;;
  *) echo "Usage: scripts/code.sh map|check [game-dir]" >&2; exit 2 ;;
esac
