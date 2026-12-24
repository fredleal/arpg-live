#!/usr/bin/env bash
# Work queue for the issue workers. Several can run at the same time.
# Usage: scripts/queue.sh claim            prints `issue=<number>`, or `none: <reason>`
#        scripts/queue.sh release <number> frees the issue when its PR is open or the work stopped
# Uses `gh api` and git: `gh issue`, `gh pr` and creating branches through the API fail in cloud sessions.
set -euo pipefail

repo="${GITHUB_REPOSITORY:-fredleal/arpg-live}"
owner="${repo%%/*}"
limit=3 # PRs waiting for Fred plus issues in progress (ADR 0007).

# Issues listed under the "Depends on" heading of an issue body.
dependencies() {
  awk 'tolower($0) ~ /^#+ +depends on/ { on = 1; next } /^#+ / { on = 0 } on' | grep -oE '#[0-9]+' | tr -d '#' || true
}

# An issue stays open until the release, so "done" means that develop has a commit that closes it.
is_merged() {
  [ -n "$(git log origin/develop --extended-regexp --regexp-ignore-case --grep="(close[sd]?|fix(e[sd])?|resolve[sd]?) #$1([^0-9]|\$)" --format=%h -n 1)" ]
}

in_progress() {
  git ls-remote origin 'refs/heads/claim/issue-*' | wc -l
}

# Takes the lock on an issue: a branch with a commit of its own. The first push creates the branch, and the
# others are refused because their commits are unrelated. Removing a label does not work as a lock, because
# concurrent requests all succeed.
lock() {
  local commit output
  commit=$(git commit-tree "origin/develop^{tree}" -m "chore: claim issue $1" -m "$(cat /proc/sys/kernel/random/uuid)")
  if output=$(git push --quiet origin "$commit:refs/heads/claim/issue-$1" 2>&1); then
    return 0
  fi
  if [ -z "$(git ls-remote origin "refs/heads/claim/issue-$1")" ]; then
    echo "Could not reserve #$1: $output" >&2
    exit 1
  fi
  return 1
}

unlock() {
  git push --quiet origin --delete "refs/heads/claim/issue-$1"
}

claim() {
  local prs waiting working number body dependency blocked
  if [ "$(git rev-parse --is-shallow-repository)" = true ]; then
    git fetch --quiet --unshallow origin
  fi
  git fetch --quiet origin +refs/heads/develop:refs/remotes/origin/develop
  prs=$(gh api --paginate "repos/$repo/pulls?state=open&per_page=100" --jq '.[] | {labels: [.labels[].name], body}')
  waiting=$(jq -s '[.[] | select(.labels | index("waiting-for-fred"))] | length' <<<"$prs")
  working=$(in_progress)
  if [ $((waiting + working)) -ge "$limit" ]; then
    echo "none: $waiting pull requests wait for Fred and $working issues are in progress (limit $limit)"
    return
  fi

  for number in $(gh api --paginate "repos/$repo/issues?labels=agent:ready&state=open&creator=$owner&sort=created&direction=asc&per_page=100" \
    --jq '.[] | select(.pull_request | not) | .number'); do
    if jq -r '.body // ""' <<<"$prs" | grep -qiE "(close[sd]?|fix(e[sd])?|resolve[sd]?) #$number([^0-9]|\$)" || is_merged "$number"; then
      continue
    fi
    body=$(gh api "repos/$repo/issues/$number" --jq '.body // ""')
    blocked=""
    for dependency in $(dependencies <<<"$body"); do
      is_merged "$dependency" || blocked="$blocked #$dependency"
    done
    if [ -n "$blocked" ]; then
      echo "skipped #$number: waits for$blocked" >&2
      continue
    fi
    if ! lock "$number"; then
      echo "skipped #$number: another agent has it" >&2
      continue
    fi
    # Agents that start together all passed the first count, so count again now that the lock is visible.
    if [ $((waiting + $(in_progress))) -gt "$limit" ]; then
      unlock "$number"
      echo "none: other agents filled the queue (limit $limit)"
      return
    fi
    gh api "repos/$repo/issues/$number/labels" -f 'labels[]=agent:working' --silent
    gh api -X DELETE "repos/$repo/issues/$number/labels/agent:ready" --silent
    echo "issue=$number"
    return
  done
  echo "none: no issue is ready"
}

release() {
  gh api -X DELETE "repos/$repo/issues/$1/labels/agent:working" --silent 2>/dev/null || true
  if [ -n "$(git ls-remote origin "refs/heads/claim/issue-$1")" ]; then
    unlock "$1"
  fi
  echo "released #$1"
}

case "${1:-}" in
  claim) claim ;;
  release) release "${2:?issue number}" ;;
  *) echo "Usage: $0 claim | release <number>" >&2; exit 2 ;;
esac
