#!/usr/bin/env bash
# Glue around the reviewer agents (docs/agent-prompts/reviewer.md and release-reviewer.md).
# Usage: scripts/review.sh start|release|explain|post
#        `release` runs after `start` and needs a checkout with the merge commit and the history of both sides
# Needs GH_TOKEN, GITHUB_REPOSITORY and PR; `post` also needs REVIEW (JSON) and HEAD_SHA.
set -euo pipefail

repo="$GITHUB_REPOSITORY"
marker="<!-- pr-review -->"

# Waits only for the quick checks: reading the code does not need the build, and `night-merge` and the rulesets wait
# for it (docs/ci-speed.md). A build that is already red stops the review too.
wait_for_quality() {
  local attempt buckets
  # At most 15 minutes, less than the time limit of the job.
  for attempt in {1..90}; do
    # A release also has the runs of the push to `develop`, with the same names. They do not count here.
    buckets=$(gh pr checks "$PR" --repo "$repo" --json name,bucket,event \
      --jq '.[] | select(.event != "push" and (.name == "godot-build" or .name == "godot-quality")) | "\(.name) \(.bucket)"' || true)
    if grep -qE ' (fail|cancel|skipping)$' <<<"$buckets"; then
      echo "::error::No review yet, because a check did not pass: $(grep -vE ' (pass|pending)$' <<<"$buckets" | tr '\n' ' ')"
      return 1
    fi
    if grep -q '^godot-quality pass$' <<<"$buckets"; then
      return
    fi
    sleep 10
  done
  echo "::error::No review: godot-quality did not end in time. Run this job again."
  return 1
}

# GitHub refuses a diff of more than 300 files, which one from `night` can have. The list of files has the
# same changes, and says so where a file is too large or not a text.
diff_by_file() {
  gh api --paginate "repos/$repo/pulls/$PR/files" \
    --jq '.[] | select(.filename | endswith(".uid") | not)
      | "diff --git a/\(.previous_filename // .filename) b/\(.filename) (\(.status))\n\(.patch // "(no text to show)")"'
}

# A new push makes the previous verdict stale. Then wait for the quick checks.
start() {
  gh api -X DELETE "repos/$repo/issues/$PR/labels/pre-approved" --silent 2>/dev/null || true
  if [ "${HAS_CLAUDE_TOKEN:-}" != true ]; then
    return
  fi
  wait_for_quality

  mkdir -p build/review
  gh api "repos/$repo/pulls/$PR" --jq '"# \(.title)\n\nBase: \(.base.ref)\nHead: \(.head.ref)\n\n\(.body)"' > build/review/pr.md
  # GitHub refuses the diff of a big release. `release` makes its own, by area.
  if [ "$(sed -n 3p build/review/pr.md)" != 'Base: main' ]; then
    gh pr diff "$PR" --repo "$repo" > build/review/pr.diff || diff_by_file > build/review/pr.diff
  fi
  scripts/code.sh map > build/review/map.txt
}

# What only a release needs: the diff by area, the issues it closes and what earlier reviews reported.
release() {
  if [ "${HAS_CLAUDE_TOKEN:-}" != true ]; then
    return
  fi
  local numbers number
  mkdir -p build/review/diff
  area rules game/sim game/core
  area features game ':!game/sim' ':!game/core' ':!game/tests'
  area tests game/tests
  area pipeline .github scripts tools Taskfile.yml .claude docs/agent-prompts
  area docs docs README.md AGENTS.md CLAUDE.md LICENSE ':!docs/agent-prompts'
  area other . ':!game' ':!.github' ':!scripts' ':!tools' ':!Taskfile.yml' ':!.claude' ':!docs' ':!*.md' ':!LICENSE'
  git diff --stat=160 HEAD^1 HEAD > build/review/files.txt

  # The issues that the description closes, and then the pull requests that were merged into this one.
  numbers=$(gh api "repos/$repo/pulls/$PR" --jq '.body // ""' |
    grep -oiE '(close[sd]?|fix(e[sd])?|resolve[sd]?) #[0-9]+' | grep -oE '[0-9]+' | sort -un || true)
  for number in $numbers; do
    gh api "repos/$repo/issues/$number" --jq '"# #\(.number) \(.title)\n\n\(.body)\n"'
  done > build/review/issues.md

  # From git, because GitHub lists only the first 250 commits of a pull request.
  numbers=$(git log --merges --format=%s HEAD^1..HEAD^2 |
    sed -nE 's/^Merge pull request #([0-9]+) from .*/\1/p' | sort -un)
  for number in $numbers; do
    printf '# From the review of #%s\n\n' "$number"
    gh api --paginate "repos/$repo/issues/$number/comments" \
      --jq ".[] | select(.user.login == \"github-actions[bot]\" and (.body | startswith(\"$marker\"))) | .body" |
      awk '/^\*\*Problems\*\*/ { on = 1; next } /^\*\*Try it\*\*/ { on = 0 } on && NF'
  done > build/review/notes.md
}

# One diff per area, so that the reviewer can read it in parts. The .uid files are generated.
area() {
  local name="$1"
  shift
  git diff HEAD^1 HEAD -- "$@" ':!*.uid' > "build/review/diff/$name.diff"
}

# The action hides why Claude stopped, and the job is already red. Print only the final error, never the conversation.
explain() {
  jq -r '[.. | objects | select(.type? == "result")] | last
    | "::error::Reviewer stopped (\(.subtype), API status \(.api_error_status // "none")): \((.result // (.errors // [] | tostring))[0:300] | gsub("[\r\n]+"; " "))"' \
    "${RUNNER_TEMP}/claude-execution-output.json" || echo "The reviewer stopped before it wrote why."
  echo "::error::There was no review, so this check stays red. If the subscription is at its limit, run this job again after it renews."
}

# Comments, and then fails when the review does not approve, so that a required check blocks the merge.
post() {
  if [ "${HAS_CLAUDE_TOKEN:-}" != true ]; then
    echo "::error::There was no review: the CLAUDE_CODE_OAUTH_TOKEN secret is not set."
    exit 1
  fi
  local body id verdict files own_rules
  # The answer goes to a public comment. Never publish something shaped like a credential.
  if grep -qE '(sk-ant-[A-Za-z0-9_-]{16}|gh[pousr]_[A-Za-z0-9]{16}|github_pat_[A-Za-z0-9_]{16}|vcp_[A-Za-z0-9]{16}|eyJ[A-Za-z0-9_-]{20,}\.)' <<<"$REVIEW"; then
    echo "::error::The review contains text that looks like a credential, so it was not posted."
    exit 1
  fi
  # A PR that edits the reviewer is judged by its own edited copy, so it cannot earn the label. AGENTS.md,
  # CLAUDE.md and .claude/ are not listed: the action restores those from the base branch.
  files=$(gh api --paginate "repos/$repo/pulls/$PR/files" --jq '.[].filename')
  own_rules=$(grep -E '^(docs/agent-prompts/reviewer\.md|docs/agent-prompts/release-reviewer\.md|scripts/(review|code)\.sh|Taskfile\.yml|\.github/workflows/(claude|release)-review\.yml)$' <<<"$files" || true)
  body=$(jq -er --arg marker "$marker" --arg sha "${HEAD_SHA:0:7}" --arg own "$own_rules" '
    def line: gsub("[\r\n]+"; " ");
    ([.problems[] | select(.blocks_merge)] | length) as $blocking
    | [$marker,
       (if .verdict == "pre-approved" and $blocking == 0 then "### Review: nothing blocks the merge" else "### Review: changes needed" end),
       "", .summary,
       (if $own == "" then empty else "", "**This PR changes the reviewer itself**, so it does not get `pre-approved`. Check these files yourself: \($own | split("\n") | map("`" + . + "`") | join(", "))." end),
       (if .areas then "", "**Risk by area**", "", (.areas[] | "- **\(.area | line): \(.risk).** \(.why | line)") else empty end),
       "", "**Problems**", "",
       (if (.problems | length) == 0 then "None found."
        else (.problems | sort_by(.blocks_merge | not)[] | "- \(if .blocks_merge then "**Blocks the merge.** " else "" end)`\(.file):\(.line)` \(.description | line)") end),
       "", "**Try it**", "",
       (.try_it | to_entries[] | "\(.key + 1). \(.value | line)"),
       (if .undo then "", "**If something goes wrong**", "", (.undo | line) else empty end),
       "", "Automated review of `\($sha)`. Fred decides."]
    | join("\n")' <<<"$REVIEW")
  verdict=$(jq -r 'if .verdict == "pre-approved" and ([.problems[] | select(.blocks_merge)] | length) == 0 then "yes" else "no" end' <<<"$REVIEW")

  id=$(gh api --paginate "repos/$repo/issues/$PR/comments" \
    --jq ".[] | select(.user.login == \"github-actions[bot]\" and (.body | startswith(\"$marker\"))) | .id" | head -n 1)
  if [ -n "$id" ]; then
    gh api -X PATCH "repos/$repo/issues/comments/$id" -f body="$body" --silent
  else
    gh api "repos/$repo/issues/$PR/comments" -f body="$body" --silent
  fi
  if [ "$verdict" != yes ]; then
    echo "::error::The review asks for changes. Read its comment on the pull request: https://github.com/$repo/pull/$PR"
    exit 1
  fi
  if [ -z "$own_rules" ]; then
    gh api "repos/$repo/issues/$PR/labels" -f 'labels[]=pre-approved' --silent
  fi
}

case "$1" in
  start) start ;;
  release) release ;;
  explain) explain ;;
  post) post ;;
  *) echo "Unknown action: $1" >&2; exit 2 ;;
esac
