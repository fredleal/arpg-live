#!/usr/bin/env bash
# The numbers of merges and of pull requests in CI (docs/metrics.md).
# Usage: scripts/metrics.sh compare   in a checkout of the merge commit of a pull request and its parents, writes
#                                     build/metrics-out/comment.md. Run it through `task metrics:compare`.
#                                     It fails when the speed gate does (tools/measure/gate.mjs).
#        scripts/metrics.sh noise <runs>  compares the commit with itself. Run it through `task metrics:noise`.
#        scripts/metrics.sh save      saves build/metrics-out/metrics.json on the branch `metrics`.
#                                     Needs GH_TOKEN, GITHUB_REPOSITORY, GITHUB_SHA and GITHUB_REF_NAME.
set -euo pipefail
shopt -s inherit_errexit

out=build/metrics-out
report=tools/measure/report.mjs

# Measures a base and, in the folder of a checkout, a head, in one job, so that the times can be compared. The base
# is measured with its own tools, apart from the times per tick. Releases use it too (scripts/release.sh).
versions() { # <base ref> <folder of the head>
  local folder
  rm -rf build/base
  git worktree prune
  git worktree add --quiet --detach build/base "$1"
  # The base may pin another version of the browser.
  task --dir build/base setup:browser
  # Both versions in turns, which is fairer for the times than one after the other.
  if task --dir "$2" bench BASE="$1"; then
    mkdir -p build/base/build/bench
    jq '{current: .base}' "$2/build/bench/result.json" >build/base/build/bench/result.json
    for folder in build/base "$2"; do
      task --dir "$folder" import setup:web
    done
    # At the same time, because what is limited here is counted, not timed. The times per tick are measured already.
    (cd build/base && scripts/measure.sh) &
    local base_measure=$!
    (cd "$2" && scripts/measure.sh)
    wait "$base_measure"
  else
    task --dir build/base measure
    task --dir "$2" measure
    echo "::warning::The times per tick were not measured in turns; they are from the two separate runs."
    # Which of the two separate times differ by noise only, which only the benchmark decides.
    godot --headless --path "$2/game" -s res://features/bench/bench.gd -- compare \
      "$PWD/build/base/build/metrics.json" "$(realpath "$2")/build/metrics.json" "$(realpath "$2")/build/bench/result.json"
  fi
}

compare() {
  local bench=build/bench/result.json
  rm -rf "$out"
  mkdir -p "$out"
  if git diff --quiet HEAD^1 HEAD -- . ':!docs' ':!*.md'; then
    echo "**Numbers:** not measured, because only documents changed." >"$out/comment.md"
    return
  fi
  versions HEAD^1 .
  node "$report" comment build/base/build/metrics.json build/metrics.json "$bench" >"$out/comment.md"
  gate "$bench"
}

# The speed gate. Its verdict goes under the numbers, and it fails when something grew past its limit.
gate() { # <result of the benchmark>
  local accepted status=0
  mapfile -t accepted < <(git diff --name-only --diff-filter=AM HEAD^1 HEAD -- 'docs/growth/*.json')
  node tools/measure/gate.mjs build/base/build/metrics.json build/metrics.json "$1" "${accepted[@]}" \
    >"$out/gate.md" || status=$?
  printf '\n%s\n' "$(cat "$out/gate.md")" >>"$out/comment.md"
  cat "$out/comment.md"
  [ "$status" = 0 ] || echo "::error::The speed gate failed: see what grew above."
  return "$status"
}

# Runs of one and the same commit, to see that the limits are wider than the noise of this machine.
noise() { # <how many>
  rm -rf build/noise
  mkdir -p build/noise
  for run in $(seq "$1"); do
    task bench BASE=HEAD
    cp build/bench/result.json "build/noise/$run.json"
  done
  node tools/measure/noise.mjs build/noise/*.json
}

entries=build/metrics-branch

fetch_entries() {
  rm -rf "$entries"
  mkdir -p "$entries"
  git fetch --quiet --depth=1 origin metrics
  git archive FETCH_HEAD merges | tar x -C "$entries"
}

write_readme() { # <file>
  fetch_entries
  node "$report" readme "$entries/merges" >"$1"
}

write_chart() { # <file>, one of the names that `report.mjs charts` writes
  fetch_entries
  node "$report" charts "$entries/merges" "$(dirname "$1")" >/dev/null
}

save_charts() {
  local name names writer
  fetch_entries
  names=$(node "$report" charts "$entries/merges" "$out/charts")
  for name in $names; do
    # Only a file that is already there is written again before each attempt.
    writer=""
    if gh api "repos/$repo/contents/charts/$name?ref=metrics" --silent 2>/dev/null; then
      writer=write_chart
    fi
    save_file metrics "charts/$name" "docs: chart up to ${GITHUB_SHA:0:7}" "$out/charts/$name" "$writer"
  done
}

save() {
  local pull date path
  repo="$GITHUB_REPOSITORY"
  # shellcheck source=scripts/save-file.sh
  source scripts/save-file.sh
  pull=$(gh api "repos/$repo/commits/$GITHUB_SHA/pulls" \
    --jq "[.[] | select(.merge_commit_sha == \"$GITHUB_SHA\")][0].number // empty")
  # In UTC, so that the names sort by time.
  date=$(TZ=UTC0 git show -s --format=%cd --date=format-local:%Y%m%dT%H%M%SZ "$GITHUB_SHA")
  path="merges/$date-$GITHUB_SHA.json"
  node "$report" entry "$out/metrics.json" "$pull" "$GITHUB_REF_NAME" >"$out/entry.json"
  ensure_branch metrics "The numbers of every merge, written by CI." "chore: start metrics branch"
  # A re-run of the same commit keeps the first numbers.
  if ! gh api "repos/$repo/contents/$path?ref=metrics" --silent 2>/dev/null; then
    save_file metrics "$path" "chore: numbers of ${GITHUB_SHA:0:7}" "$out/entry.json"
  fi
  # Before the README, which shows them.
  save_charts
  save_file metrics README.md "docs: numbers up to ${GITHUB_SHA:0:7}" "$out/README.md" write_readme
}

case "${1:-}" in
  compare) compare ;;
  save) save ;;
  noise) noise "$2" ;;
  versions) versions "$2" "$3" ;;
  *) echo "Usage: $0 compare | noise <runs> | save | versions <base> <head folder>" >&2; exit 2 ;;
esac
