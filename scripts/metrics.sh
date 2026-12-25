#!/usr/bin/env bash
# The numbers of merges and of pull requests in CI (docs/metrics.md).
# Usage: scripts/metrics.sh compare   in a checkout of the merge commit of a pull request and its parents, writes
#                                     build/metrics-out/comment.md. Run it through `task metrics:compare`.
#        scripts/metrics.sh save      saves build/metrics-out/metrics.json on the branch `metrics`.
#                                     Needs GH_TOKEN, GITHUB_REPOSITORY, GITHUB_SHA and GITHUB_REF_NAME.
set -euo pipefail
shopt -s inherit_errexit

out=build/metrics-out
report=tools/measure/report.mjs

# The base is measured with its own tools, in the same job as the head, so that the times can be compared.
compare() {
  local bench=build/bench/result.json
  rm -rf "$out" build/base
  mkdir -p "$out"
  git worktree prune
  git worktree add --quiet --detach build/base HEAD^1
  task --dir build/base measure
  task measure
  # Both versions in turns, which is fairer for the times than one after the other.
  if ! task bench BASE=HEAD^1; then
    echo "::warning::The times per tick were not measured in turns; they are from the two separate runs."
    rm -f "$bench"
  fi
  node "$report" comment build/base/build/metrics.json build/metrics.json "$bench" >"$out/comment.md"
  cat "$out/comment.md"
}

write_readme() { # <file>
  local entries=build/metrics-branch
  rm -rf "$entries"
  mkdir -p "$entries"
  git fetch --quiet --depth=1 origin metrics
  git archive FETCH_HEAD merges | tar x -C "$entries"
  node "$report" readme "$entries/merges" >"$1"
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
  save_file metrics README.md "docs: numbers up to ${GITHUB_SHA:0:7}" "$out/README.md" write_readme
}

case "${1:-}" in
  compare) compare ;;
  save) save ;;
  *) echo "Usage: $0 compare | save" >&2; exit 2 ;;
esac
