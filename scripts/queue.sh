#!/usr/bin/env bash
# Work queue for the issue workers. Several can run at the same time.
# Usage: scripts/queue.sh claim            prints `issue=<number>`, or `none: <reason>`
#        scripts/queue.sh release <number> frees the issue when its PR is open or the work stopped; without an
#                                          open PR the issue gets `agent:ready` back
#        scripts/queue.sh expire           releases what an agent has had for too long: it stopped without a word
#
# Reservations are empty commits on the branch `agent-queue`: "claim issue N" or "release issue N". Two agents
# that write at the same time build on the same commit, so git accepts the first push and refuses the second,
# which then starts over. Labels cannot do this, because concurrent requests all succeed.
# Cloud sessions cannot use `gh issue` or `gh pr`, create branches through the API or delete branches.
set -euo pipefail

repo="${GITHUB_REPOSITORY:-fredleal/arpg-live}"
owner="${repo%%/*}"
queue=agent-queue
base=night # Where the agents start from and where their work goes (ADR 0026).
limit=14 # PRs waiting for Fred plus issues in progress. Back to 3 after 2027-01-03 (ADR 0007).

# Issues listed under the "Depends on" heading of an issue body.
dependencies() {
  awk 'tolower($0) ~ /^#+ +depends on/ { on = 1; next } /^#+ / { on = 0 } on' | grep -oE '#[0-9]+' | tr -d '#' || true
}

# An issue stays open until the release, so "done" means that `night` has a commit that closes it.
is_merged() {
  [ -n "$(git log "origin/$base" --extended-regexp --regexp-ignore-case --grep="(close[sd]?|fix(e[sd])?|resolve[sd]?) #$1([^0-9]|\$)" --format=%h -n 1)" ]
}
# An agent opens its PR within two hours. One that stops at a usage limit before that often never comes back.
stale_seconds=$((4 * 3600))

# True if one of the open pull requests in $1 closes the issue $2.
has_open_pr() {
  jq -r '.body // ""' <<<"$1" | grep -qiE "(close[sd]?|fix(e[sd])?|resolve[sd]?) #$2([^0-9]|\$)"
}

fetch_queue() {
  git fetch --quiet origin "+refs/heads/$queue:refs/remotes/origin/$queue"
}

# Numbers of the issues that agents have right now, or only of those claimed before the time $1.
reserved() {
  git log --reverse --format='%ct %s' "origin/$queue" |
    awk -v before="${1:-0}" '$3 == "claim" { held[$5] = $1 } $3 == "release" { delete held[$5] }
      END { for (issue in held) if (!before || held[issue] < before) print issue }'
}

# Appends one entry. Returns 1 if another agent wrote first; stops the script on any other failure.
record() {
  # `set -e` is off here, because callers test the result: every step that can fail needs its own exit.
  local tip commit output
  tip=$(git rev-parse --verify "origin/$queue") || exit 1
  # The random line keeps two agents from building the very same commit, which git would accept twice.
  commit=$(git commit-tree "$tip^{tree}" -p "$tip" -m "chore: $1 issue $2" -m "$(date +%s)-$$-$RANDOM$RANDOM$RANDOM") || exit 1
  if output=$(git push --quiet origin "$commit:refs/heads/$queue" 2>&1); then
    return 0
  fi
  fetch_queue
  if [ "$(git rev-parse "origin/$queue")" = "$tip" ]; then
    echo "Could not $1 #$2: $output" >&2
    exit 1
  fi
  sleep "$((RANDOM % 3)).$((RANDOM % 10))"
  return 1
}

# Prints the first issue that can start now.
next_issue() {
  local prs="$1" held="$2" ready number body dependency blocked
  ready=$(gh api --paginate "repos/$repo/issues?labels=agent:ready&state=open&creator=$owner&sort=created&direction=asc&per_page=100" \
    --jq '.[] | select((.pull_request | not) and ([.labels[].name] | any(. == "needs-info" or . == "blocked") | not)) | .number') || exit 1
  for number in $ready; do
    if has_open_pr "$prs" "$number" || is_merged "$number"; then
      continue
    fi
    if grep -qx "$number" <<<"$held"; then
      echo "skipped #$number: another agent has it" >&2
      continue
    fi
    body=$(gh api "repos/$repo/issues/$number" --jq '.body // ""') || exit 1
    blocked=""
    for dependency in $(dependencies <<<"$body"); do
      is_merged "$dependency" || blocked="$blocked #$dependency"
    done
    if [ -n "$blocked" ]; then
      echo "skipped #$number: waits for$blocked" >&2
      continue
    fi
    echo "$number"
    return
  done
}

claim() {
  local prs waiting held working number
  while true; do
    fetch_queue
    git fetch --quiet origin "+refs/heads/$base:refs/remotes/origin/$base"
    prs=$(gh api --paginate "repos/$repo/pulls?state=open&per_page=100" --jq '.[] | {labels: [.labels[].name], body}')
    waiting=$(jq -s '[.[] | select(.labels | index("waiting-for-fred"))] | length' <<<"$prs")
    held=$(reserved)
    working=$(grep -c . <<<"$held" || true)
    if [ $((waiting + working)) -ge "$limit" ]; then
      echo "none: $waiting pull requests wait for Fred and $working issues are in progress (limit $limit)"
      return
    fi
    number=$(next_issue "$prs" "$held")
    if [ -z "$number" ]; then
      echo "none: no issue is ready"
      return
    fi
    if record claim "$number"; then
      break
    fi
  done
  # The reservation counts from here, so print it first. The labels only show it to people.
  echo "issue=$number"
  gh api "repos/$repo/issues/$number/labels" -f 'labels[]=agent:working' --silent || echo "Could not add agent:working" >&2
  gh api -X DELETE "repos/$repo/issues/$number/labels/agent:ready" --silent || echo "Could not remove agent:ready" >&2
}

# Gives back the label that `claim` took, unless a pull request is waiting.
make_ready() {
  local prs
  prs=$(gh api --paginate "repos/$repo/pulls?state=open&per_page=100" --jq '.[] | {body}') || exit 1
  if ! has_open_pr "$prs" "$1"; then
    gh api "repos/$repo/issues/$1/labels" -f 'labels[]=agent:ready' --silent
  fi
}

# With a time as $2, only a reservation from before it: another agent may have claimed the issue again since.
release() {
  local before="${2:-0}"
  fetch_queue
  # Only an issue that an agent has: release must not offer any other issue to the agents. The label comes
  # first, while the reservation still holds, so that a release that GitHub interrupts can be run again.
  # A label on an issue that was claimed again meanwhile does no harm: `claim` skips what an agent has.
  if reserved "$before" | grep -qx "$1"; then
    make_ready "$1"
  elif [ "$before" -gt 0 ]; then
    return
  fi
  gh api -X DELETE "repos/$repo/issues/$1/labels/agent:working" --silent 2>/dev/null || true
  while reserved "$before" | grep -qx "$1"; do
    if record release "$1"; then
      echo "released #$1"
      return
    fi
    fetch_queue
  done
  [ "$before" -gt 0 ] || echo "released #$1"
}

expire() {
  local before number
  before=$(($(date +%s) - stale_seconds))
  fetch_queue
  for number in $(reserved "$before"); do
    release "$number" "$before"
  done
}

case "${1:-}" in
  claim) claim ;;
  release) release "${2:?issue number}" ;;
  expire) expire ;;
  *) echo "Usage: $0 claim | release <number> | expire" >&2; exit 2 ;;
esac
