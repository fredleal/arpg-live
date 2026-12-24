#!/usr/bin/env bash
# Glue around the reviewer agent (docs/agent-prompts/reviewer.md).
# Usage: scripts/review.sh start|explain|post
# Needs GH_TOKEN, GITHUB_REPOSITORY and PR; `post` also needs REVIEW (JSON) and HEAD_SHA.
set -euo pipefail

repo="$GITHUB_REPOSITORY"
marker="<!-- pr-review -->"

# A new push makes the previous verdict stale. Then wait for the required checks.
start() {
  gh api -X DELETE "repos/$repo/issues/$PR/labels/pre-approved" --silent 2>/dev/null || true
  if [ "${HAS_CLAUDE_TOKEN:-}" != true ]; then
    return
  fi
  local attempt checks
  for attempt in 1 2 3 4 5 6; do
    # Exits non-zero while checks are pending, so look at the text and not at the status.
    checks=$(gh pr checks "$PR" --repo "$repo" --required 2>&1 || true)
    if grep -q '^godot-build' <<<"$checks"; then break; fi
    sleep 10
  done
  gh pr checks "$PR" --repo "$repo" --required --watch --fail-fast --interval 15

  mkdir -p build/review
  gh api "repos/$repo/pulls/$PR" --jq '"# \(.title)\n\nBase: \(.base.ref)\nHead: \(.head.ref)\n\n\(.body)"' > build/review/pr.md
  gh pr diff "$PR" --repo "$repo" > build/review/pr.diff
  scripts/code.sh map > build/review/map.txt
}

# The action hides why Claude stopped. Print only the final error, never the conversation.
explain() {
  jq -r '[.. | objects | select(.type? == "result")] | last
    | "::error::Reviewer stopped (\(.subtype), API status \(.api_error_status // "none")): \((.result // (.errors // [] | tostring))[0:300] | gsub("[\r\n]+"; " "))"' \
    "${RUNNER_TEMP}/claude-execution-output.json"
}

post() {
  if [ "${HAS_CLAUDE_TOKEN:-}" != true ]; then
    echo "::notice::Review skipped: the CLAUDE_CODE_OAUTH_TOKEN secret is not set."
    return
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
  own_rules=$(grep -E '^(docs/agent-prompts/reviewer\.md|scripts/(review|code)\.sh|Taskfile\.yml|\.github/workflows/claude-review\.yml)$' <<<"$files" || true)
  body=$(jq -er --arg marker "$marker" --arg sha "${HEAD_SHA:0:7}" --arg own "$own_rules" '
    def line: gsub("[\r\n]+"; " ");
    ([.problems[] | select(.blocks_merge)] | length) as $blocking
    | [$marker,
       (if .verdict == "pre-approved" and $blocking == 0 then "### Review: nothing blocks the merge" else "### Review: changes needed" end),
       "", .summary,
       (if $own == "" then empty else "", "**This PR changes the reviewer itself**, so it does not get `pre-approved`. Check these files yourself: \($own | split("\n") | map("`" + . + "`") | join(", "))." end),
       "", "**Problems**", "",
       (if (.problems | length) == 0 then "None found."
        else (.problems | sort_by(.blocks_merge | not)[] | "- \(if .blocks_merge then "**Blocks the merge.** " else "" end)`\(.file):\(.line)` \(.description | line)") end),
       "", "**Try it**", "",
       (.try_it | to_entries[] | "\(.key + 1). \(.value | line)"),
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
  if [ "$verdict" = yes ] && [ -z "$own_rules" ]; then
    gh api "repos/$repo/issues/$PR/labels" -f 'labels[]=pre-approved' --silent
  fi
}

case "$1" in
  start) start ;;
  explain) explain ;;
  post) post ;;
  *) echo "Unknown action: $1" >&2; exit 2 ;;
esac
