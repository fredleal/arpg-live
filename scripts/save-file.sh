#!/usr/bin/env bash
# Saves files on the data branches that CI writes (`evidence`, `metrics`). Source it; it needs GH_TOKEN and $repo.

# Creates an orphan branch with one README, unless it exists.
ensure_branch() { # <branch> <text of the README> <commit message>
  local tree commit
  if gh api "repos/$repo/git/ref/heads/$1" --silent 2>/dev/null; then
    return
  fi
  tree=$(gh api "repos/$repo/git/trees" -f 'tree[][path]=README.md' -f 'tree[][mode]=100644' -f 'tree[][type]=blob' \
    -f "tree[][content]=$2" --jq .sha) || return 1
  commit=$(gh api "repos/$repo/git/commits" -f message="$3" -f tree="$tree" --jq .sha) || return 1
  # Another job may have created it in the meantime.
  gh api "repos/$repo/git/refs" -f ref="refs/heads/$1" -f sha="$commit" --silent ||
    gh api "repos/$repo/git/ref/heads/$1" --silent
}

# Adds one file to a branch. Two jobs that save at the same moment build on the same commit, and GitHub refuses
# one of them with 409: that one waits a little and tries again. Any other error stops at once.
# To replace a file, name a command that writes it again: it runs before each attempt, after the version to
# replace was read, so a change by another job is never lost.
save_file() { # <branch> <path> <message> <file> [<command that writes the file>]
  local branch="$1" path="$2" message="$3" file="$4" write="${5:-}" attempt output sha=""
  for attempt in 1 2 3 4 5 6 7 8; do
    if [ -n "$write" ]; then
      sha=$(gh api "repos/$repo/contents/$path?ref=$branch" --jq .sha) || return 1
      "$write" "$file" || return 1
    fi
    if output=$(jq -n --rawfile content <(base64 -w0 "$file") --arg message "$message" --arg branch "$branch" \
      --arg sha "$sha" '{message: $message, content: $content, branch: $branch} + if $sha == "" then {} else {sha: $sha} end' |
      gh api -X PUT "repos/$repo/contents/$path" --input - --silent 2>&1); then
      return
    fi
    [[ "$output" == *"HTTP 409"* ]] || break
    sleep "$((RANDOM % attempt + 1)).$((RANDOM % 10))"
  done
  echo "Could not save $path after $attempt attempts: $output" >&2
  return 1
}
