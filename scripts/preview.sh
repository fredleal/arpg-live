#!/usr/bin/env bash
# Publishes or removes the temporary preview of a pull request (ADR 0012).
# Usage: scripts/preview.sh publish|remove <pr-number>
# Needs GH_TOKEN and GITHUB_REPOSITORY. VERCEL_TOKEN is optional: without it there is no preview URL.
set -euo pipefail

action="$1"
pr="$2"
repo="$GITHUB_REPOSITORY"
project="arpg-live-preview"
marker="<!-- pr-preview -->"

vercel() {
  tools/web/node_modules/.bin/vercel "$@" --scope "${VERCEL_SCOPE:-fredleals-projects}" --token "$VERCEL_TOKEN"
}

# Vercel makes the first deployment of a new project its production one, so that must not be a PR.
# A placeholder page takes that place once.
ensure_project() {
  local count page
  count=$(vercel list "$project" --environment production --json 2>/dev/null | jq '.deployments | length' || true)
  if [ "${count:-0}" -gt 0 ]; then
    return
  fi
  page=$(mktemp -d)
  echo "<!doctype html><title>ARPG Live previews</title><p>Pull request previews of <a href=\"https://github.com/$repo\">ARPG Live</a>. The game is at the link in the repository.</p>" > "$page/index.html"
  vercel deploy "$page" --project "$project" --create-if-missing --yes --prod --json >/dev/null
}

# Hosts of this PR's previews.
list_previews() {
  vercel list "$project" --meta "pr=$pr" --limit 100 --json | jq -r '.deployments[]?.url | sub("^https://"; "")'
}

remove_previews_except() {
  local keep="$1" host
  list_previews | while read -r host; do
    [ "$host" = "$keep" ] || vercel remove "$host" --confirm-name "$host" </dev/null
  done
}

# One comment per PR, updated in place.
comment() {
  local body="$marker"$'\n'"$1" id
  id=$(gh api --paginate "repos/$repo/issues/$pr/comments" \
    --jq ".[] | select(.user.login == \"github-actions[bot]\" and (.body | startswith(\"$marker\"))) | .id" | head -n 1)
  if [ -n "$id" ]; then
    gh api -X PATCH "repos/$repo/issues/comments/$id" -f body="$body" --silent
  else
    gh api "repos/$repo/issues/$pr/comments" -f body="$body" --silent
  fi
}

# Screenshots live on the orphan branch `evidence`, so they outlive the preview.
save_screenshot() {
  local sha="$1" path="pr-$pr/$1.png" tree commit
  if ! gh api "repos/$repo/git/ref/heads/evidence" --silent 2>/dev/null; then
    tree=$(gh api "repos/$repo/git/trees" -f 'tree[][path]=README.md' -f 'tree[][mode]=100644' -f 'tree[][type]=blob' \
      -f 'tree[][content]=Screenshots posted by CI on pull requests.' --jq .sha)
    commit=$(gh api "repos/$repo/git/commits" -f message="chore: start evidence branch" -f tree="$tree" --jq .sha)
    gh api "repos/$repo/git/refs" -f ref=refs/heads/evidence -f sha="$commit" --silent
  fi
  # A re-run of the same commit keeps the first screenshot.
  if ! gh api "repos/$repo/contents/$path?ref=evidence" --silent 2>/dev/null; then
    jq -n --rawfile image <(base64 -w0 build/evidence/screenshot.png) --arg message "test: screenshot of PR $pr at ${sha:0:7}" \
      '{message: $message, content: $image, branch: "evidence"}' |
      gh api -X PUT "repos/$repo/contents/$path" --input - --silent
  fi
  echo "https://raw.githubusercontent.com/$repo/evidence/$path"
}

publish() {
  local state sha image host link
  read -r state sha < <(gh api "repos/$repo/pulls/$pr" --jq '"\(.state) \(.head.sha)"')
  if [ "$state" != open ]; then
    echo "PR $pr is closed; nothing to publish."
    return
  fi
  sha="${HEAD_SHA:-$sha}"
  image=$(save_screenshot "$sha")

  if [ -n "${VERCEL_TOKEN:-}" ]; then
    ensure_project
    host=$(vercel deploy build/web --project "$project" --yes --environment preview \
      --meta "pr=$pr" --meta "commit=$sha" --json |
      jq -rs '[.. | strings | select(test("^(https://)?[a-z0-9-]+\\.vercel\\.app/?$"))][0] // empty | sub("^https://"; "") | sub("/$"; "")')
    [ -n "$host" ] || { echo "Vercel returned no preview URL" >&2; exit 1; }
    remove_previews_except "$host"
    link="**[Play this version](https://$host)** (temporary, deleted when the PR closes)"
  else
    link="No preview URL: the \`VERCEL_TOKEN\` secret is not set."
  fi
  comment "### Preview"$'\n\n'"$link"$'\n\n'"Commit \`${sha:0:7}\`, opened by CI in a browser as a first-time visitor:"$'\n\n'"![Screenshot]($image)"
}

remove() {
  local sha
  if [ -n "${VERCEL_TOKEN:-}" ]; then
    remove_previews_except ""
  fi
  sha=$(gh api "repos/$repo/pulls/$pr" --jq .head.sha)
  comment "### Preview"$'\n\n'"The PR is closed and its preview was deleted. Last commit \`${sha:0:7}\`:"$'\n\n'"![Screenshot](https://raw.githubusercontent.com/$repo/evidence/pr-$pr/$sha.png)"
}

case "$action" in
  publish) publish ;;
  remove) remove ;;
  *) echo "Unknown action: $action" >&2; exit 2 ;;
esac
