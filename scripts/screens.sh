#!/usr/bin/env bash
# Takes still pictures of every scene of a base and of the working tree on one machine, and compares them
# (docs/screens.md). Run it through `task screens`.
# Usage: scripts/screens.sh <base ref> [wide | upright]   with a shape it only takes the pictures, for `screens:compare`
set -euo pipefail
shopt -s inherit_errexit

base="$1"
shape="${2:-}"
root="$PWD"
out="$root/build/screens"
# shellcheck source=scripts/probe-copy.sh
source "$(dirname "$0")/probe-copy.sh"

# Both versions are built and seen with the tools of the working tree, so that only the game differs.
take() { # <checkout> <name>
  local work="$out/work/$2"
  mkdir -p "$work"
  (cd "$1" && copy_game "$work")
  add_probe "$work/game" "$root/tools/measure/probe.gd"
  panel "$work/game" 1
  export_web "$work/game" "$work/web"
  fix_fps "$work/web"
  node "$root/tools/web/screens.mjs" "$work/web" "$1/game/tests/scenes" "$out/$2" ${shape:+"$shape"}
}

rm -rf "$out" build/base
git worktree prune
git worktree add --quiet --detach build/base "$base"
take "$root/build/base" before
if git diff --quiet "$base" -- game && [ -z "$(git status --porcelain game)" ]; then
  cp -r "$out/before" "$out/after" # the same game
else
  take "$root" after
fi
[ -n "$shape" ] || task screens:compare BEFORE="$out/before" AFTER="$out/after"
