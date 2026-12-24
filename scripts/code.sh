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

# Names that tie code to a scene, a device, the clock or a file, and mathematics whose last digits
# can differ between platforms. Random numbers come only from the seeded generator inside `Rng`.
ENGINE_NAMES='Node|Object|Control|SceneTree|PackedScene|Viewport|Input|InputEvent[A-Za-z]*|InputMap|OS|Engine|Time|DisplayServer|RenderingServer|JavaScriptBridge|FileAccess|DirAccess|ResourceLoader|ResourceSaver|ProjectSettings|RandomNumberGenerator|[A-Z][A-Za-z]*[23]D'
ENGINE_CALLS='get_tree|get_node|get_parent|add_child|load|preload|await|sin|cos|tan|asin|acos|atan|atan2|sinh|cosh|tanh|angle|angle_to|angle_to_point|angle_difference|lerp_angle|rotate_toward|rotated|from_angle|slerp|pow|exp|log|ease|randi|randf|randfn|randi_range|randf_range|randomize|pick_random|shuffle'

engine_use() {
  local file outside pattern allowed found parent
  # Classes and autoloads that live outside the simulation.
  outside=$({
    scripts "$game" | grep -v "^$game/sim/" | xargs -r sed -nE 's/^class_name ([A-Za-z0-9_]+).*/|\1/p'
    sed -n '/^\[autoload\]/,/^\[[^a]/p' "$game/project.godot" | sed -nE 's/^([A-Za-z0-9_]+)=.*/|\1/p'
  } | sort -u | tr -d '\n')
  pattern='(^|[^A-Za-z0-9_])(('"$ENGINE_NAMES$outside"')([^A-Za-z0-9_]|$)|('"$ENGINE_CALLS"')[ (]|signal |@onready|\$[A-Za-z"])'
  while read -r file; do
    allowed='^$'
    if [ "$file" = "$game/sim/rng.gd" ]; then
      allowed='RandomNumberGenerator\.new|_generator\.(randi|randf|randfn|randi_range|randf_range)\('
    fi
    # grep exits with 1 when it finds nothing, and with 2 on an error.
    found=$(sed -E "s/#.*//; s/$allowed//g" "$file" | grep -nE "$pattern" || [ $? -eq 1 ])
    [ -z "$found" ] || sed "s|^|$file:|; s|\$|   <- the simulation cannot use this|" <<<"$found"
    if grep -qE '^extends ' "$file"; then
      parent=$(sed -nE 's/^extends ([A-Za-z0-9_]+).*/\1/p' "$file")
      if [[ ! "$parent" =~ ^(RefCounted|Resource)$ ]] && ! scripts "$game/sim" | xargs grep -qE "^class_name $parent( |\$)"; then
        echo "$file: extends $parent, but the simulation extends only RefCounted, Resource or its own classes"
      fi
    fi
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
