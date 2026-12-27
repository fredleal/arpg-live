#!/usr/bin/env bash
# The branch `night` collects the work of the agents while nobody is there to merge (ADR 0026).
# Usage: scripts/night.sh merge   merges one pull request into it, after its review, when the result passes too
#        scripts/night.sh retry   runs again the reviews and merges that stopped for a reason outside the pull request
# Needs GH_TOKEN and GITHUB_REPOSITORY; `merge` also needs PR, HEAD_SHA, Godot, the linter and the whole history.
set -euo pipefail

repo="${GITHUB_REPOSITORY:-fredleal/arpg-live}"
target=night
# What decides if something may be merged. A change to it waits for Fred, because it would judge itself.
own_rules='^(\.github/|\.claude/|docs/agent-prompts/|scripts/(review|night|queue|metrics)\.sh$|tools/measure/(gate\.mjs|limits\.json)$|Taskfile\.yml$|AGENTS\.md$|CLAUDE\.md$)'

# The last run of each check of a commit: `name status conclusion job`.
results() {
  gh api --paginate "repos/$repo/commits/$1/check-runs?per_page=100" \
    --jq '.check_runs[] | "\(.name) \(.status) \(.conclusion) \(.id)"'
}

# Nothing is merged before all four passed; `metrics` holds the speed gate (docs/metrics.md). The review does not wait for the build, so this does, for at most
# 10 minutes. A check that is not listed yet has not started; one that was skipped or cancelled did not pass.
check_results() {
  local found name runs waiting
  for _ in {1..60}; do
    found=$(results "$HEAD_SHA") || found=""
    waiting=""
    for name in godot-build godot-quality review metrics; do
      runs=$(grep "^$name " <<<"$found" || true)
      if grep ' completed ' <<<"$runs" | grep -qv ' completed success '; then
        echo "::error::Not merged: $name did not pass."
        return 1
      fi
      if [ -z "$runs" ] || grep -qv ' completed ' <<<"$runs"; then
        waiting="$waiting $name"
      fi
    done
    [ -n "$waiting" ] || return 0
    sleep "${WAIT_SECONDS:-10}"
  done
  echo "::error::Not merged: these checks did not end in time:$waiting. Run this job again."
  return 1
}

check_files() {
  local files
  files=$(gh api --paginate "repos/$repo/pulls/$PR/files" --jq '.[].filename' | grep -E "$own_rules" || true)
  if [ -n "$files" ]; then
    echo "::error::Not merged: it changes the rules of the pipeline, so it waits for Fred: $(tr '\n' ' ' <<<"$files")"
    return 1
  fi
}

# Other pull requests may have been merged since the checks ran, so the exact result is tested before it is pushed.
# If another merge is faster, git refuses the push and this starts over.
merge() {
  local attempt title branch
  title=$(gh api "repos/$repo/pulls/$PR" --jq .title)
  branch=$(gh api "repos/$repo/pulls/$PR" --jq .head.ref)
  check_files
  check_results
  git config user.name "github-actions[bot]"
  git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
  for attempt in 1 2 3 4 5 6; do
    git fetch --quiet origin "+refs/heads/$target:refs/remotes/origin/$target" "+refs/heads/$branch:refs/remotes/origin/$branch"
    if [ "$(git rev-parse "origin/$branch")" != "$HEAD_SHA" ]; then
      echo "The pull request has a newer commit; its own run merges that one."
      return
    fi
    git checkout --quiet --force --detach "origin/$target"
    if ! git merge --quiet --no-ff -m "Merge pull request #$PR from ${repo%%/*}/$branch" -m "$title" "$HEAD_SHA"; then
      echo "::error::Not merged: it conflicts with $target. Merge origin/$target into the branch and push."
      return 1
    fi
    # The tests are code of the pull request and do not need the token.
    env -u GH_TOKEN task lint
    env -u GH_TOKEN task test
    if push; then
      return
    fi
    echo "Another merge was faster; attempt $attempt did not count."
  done
  echo "::error::Not merged: other merges were faster 6 times. Run this job again."
  return 1
}

# Fails when another merge was faster. Any other error stops the script.
push() {
  local output login
  login=$(printf 'x-access-token:%s' "$GH_TOKEN" | base64 -w0)
  if output=$(git -c "http.https://github.com/.extraheader=AUTHORIZATION: basic $login" \
    push origin "HEAD:refs/heads/$target" 2>&1); then
    echo "Merged #$PR into $target."
    return
  fi
  if grep -qE 'fetch first|non-fast-forward|cannot lock ref' <<<"$output"; then
    return 1
  fi
  echo "::error::Not merged: $output"
  exit 1
}

# Running a review again also runs the merge that waits for it.
retry() {
  local pr sha found job
  while read -r pr sha; do
    found=$(results "$sha")
    job=$(awk '$1 == "review" && $3 == "failure" { print $4 }' <<<"$found" | tail -n 1)
    if [ -n "$job" ] && reviewed "$pr" "$sha"; then
      echo "#$pr: the review asks for changes"
      continue
    fi
    [ -n "$job" ] || job=$(awk '$1 == "night-merge" && $3 == "failure" { print $4 }' <<<"$found" | tail -n 1)
    if [ -n "$job" ]; then
      echo "#$pr: running again"
      gh api -X POST "repos/$repo/actions/jobs/$job/rerun" --silent || echo "#$pr: could not run again" >&2
    fi
  done < <(gh api --paginate "repos/$repo/pulls?state=open&base=$target&per_page=100" --jq '.[] | "\(.number) \(.head.sha)"')
}

# A red review without a comment about this commit did not run, for example at a usage limit.
reviewed() {
  local comments
  comments=$(gh api --paginate "repos/$repo/issues/$1/comments" --jq '.[] | select(.user.login == "github-actions[bot]") | .body')
  grep -q "^Automated review of \`${2:0:7}\`" <<<"$comments"
}

case "${1:-}" in
  merge) merge ;;
  retry) retry ;;
  *) echo "Usage: $0 merge|retry" >&2; exit 2 ;;
esac
