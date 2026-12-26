# shellcheck shell=bash
# A temporary copy of the game with the probe, which pauses each scene at the same tick (docs/metrics.md).
# Source it: `task measure` and `task screens` share it. Run it in the checkout of the version to copy.

# Only the files of the version, imported from scratch: what earlier commands left in game/ changes the size.
copy_game() { # <folder>, which gets <folder>/game
  git ls-files -z --cached --others --exclude-standard game |
    while IFS= read -r -d '' file; do [ ! -e "$file" ] || cp --parents "$file" "$1"; done
  godot --headless --path "$1/game" --import >"$1/import.log" 2>&1
}

# The same step as every export: the commit, and the developer panel or not (ADR 0018).
panel() { # <game> <DEV_PANEL value>
  env -u GITHUB_EVENT_NAME -u GITHUB_REF DEV_PANEL="$2" task export:panel GAME="$1"
  # The commit changes on every merge and would change the compressed size by a few bytes.
  echo 0000000 >"$1/version.txt"
}

add_probe() { # <game> <probe script>
  cp "$2" "$1/measure_probe.gd"
  sed -i 's|^\[autoload\]$|[autoload]\n\nMeasureProbe="*res://measure_probe.gd"|' "$1/project.godot"
  grep -q '^MeasureProbe=' "$1/project.godot"
}

export_web() { # <game> <folder>
  if ! "$probe_scripts/export-web.sh" "$1" "$2" >/dev/null; then
    cat "$2.log" >&2
    echo "The web export of the copy failed" >&2
    exit 1
  fi
}

# One tick per frame, whatever the speed of the machine.
fix_fps() { # <web build>
  sed -i 's|"args":\[\]|"args":["--fixed-fps","60"]|' "$1/index.html"
  grep -q -- '--fixed-fps' "$1/index.html"
}

# The web build of a copy that `copy_game` made, as the pictures are taken from it: with the probe, the panel and
# one tick per frame.
build_pictured() { # <folder of the copy> <checkout with the probe>
  add_probe "$1/game" "$2/tools/measure/probe.gd"
  panel "$1/game" 1
  export_web "$1/game" "$1/web"
  fix_fps "$1/web"
}

probe_scripts="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
