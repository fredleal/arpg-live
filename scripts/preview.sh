#!/usr/bin/env bash
# Publishes or removes the temporary preview of a pull request (ADR 0012), or updates staging (ADR 0013).
# Usage: scripts/preview.sh publish|remove <pr-number>
#        scripts/preview.sh staging
# Needs GH_TOKEN and GITHUB_REPOSITORY. VERCEL_TOKEN is optional: without it there is no preview URL.
set -euo pipefail

action="$1"
pr="${2:-}"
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

# Adds one file to a branch. Two pull requests that save at the same moment build on the same commit, and GitHub
# refuses one of them with 409: that one waits a little and tries again. Any other error stops at once.
save_file() {
  local branch="$1" path="$2" message="$3" file="$4" attempt output
  for attempt in 1 2 3 4 5 6 7 8; do
    if output=$(jq -n --rawfile content <(base64 -w0 "$file") --arg message "$message" --arg branch "$branch" \
      '{message: $message, content: $content, branch: $branch}' |
      gh api -X PUT "repos/$repo/contents/$path" --input - --silent 2>&1); then
      return
    fi
    [[ "$output" == *"HTTP 409"* ]] || break
    sleep "$((RANDOM % attempt + 1)).$((RANDOM % 10))"
  done
  echo "Could not save $path after $attempt attempts: $output" >&2
  return 1
}

# Screenshots live on the orphan branch `evidence`, so they outlive the preview.
# Prints the Markdown that shows them, per scene: the wide one and the upright one side by side.
save_screenshots() {
  local sha="$1" file scene url_name shot path images width tree commit
  if ! gh api "repos/$repo/git/ref/heads/evidence" --silent 2>/dev/null; then
    tree=$(gh api "repos/$repo/git/trees" -f 'tree[][path]=README.md' -f 'tree[][mode]=100644' -f 'tree[][type]=blob' \
      -f 'tree[][content]=Screenshots posted by CI on pull requests.' --jq .sha)
    commit=$(gh api "repos/$repo/git/commits" -f message="chore: start evidence branch" -f tree="$tree" --jq .sha)
    gh api "repos/$repo/git/refs" -f ref=refs/heads/evidence -f sha="$commit" --silent
  fi
  # The start scene first, then the others by name.
  # Read line by line, so a name with a space stays whole.
  while IFS= read -r file; do
    scene=$(basename "$file" .png)
    url_name=$(jq -rn --arg name "$scene" '$name | @uri')
    images=""
    for shot in "" upright/; do
      path="pr-$pr/$sha/$shot$url_name.png"
      # A re-run of the same commit keeps the first screenshot.
      if ! gh api "repos/$repo/contents/$path?ref=evidence" --silent 2>/dev/null; then
        # `set -e` is off inside $(...), so a failed upload needs its own exit.
        save_file evidence "$path" "test: screenshot of $scene in PR $pr at ${sha:0:7}" \
          "build/evidence/$shot$scene.png" || exit 1
      fi
      # Widths that fit next to each other in a comment; at full size the upright one drops below.
      width=600
      [ -z "$shot" ] || width=190
      images+="<img width=\"$width\" alt=\"$scene${shot:+ upright}\" src=\"https://raw.githubusercontent.com/$repo/evidence/$path\"> "
    done
    printf '\n#### %s\n\n%s\n' "$scene" "${images% }"
  done < <(
    echo build/evidence/start.png
    find build/evidence -maxdepth 1 -name '*.png' ! -name start.png | sort
  )
}

# The replays of `task replay:gif`, saved like the screenshots. Prints the Markdown that shows each with its hash.
save_replays() {
  local sha="$1" file name url_name path
  while IFS= read -r file; do
    name=$(basename "$file" .gif)
    url_name=$(jq -rn --arg name "$name" '$name | @uri')
    path="pr-$pr/$sha/replays/$url_name.gif"
    if ! gh api "repos/$repo/contents/$path?ref=evidence" --silent 2>/dev/null; then
      save_file evidence "$path" "test: replay of $name in PR $pr at ${sha:0:7}" "$file" || exit 1
    fi
    printf '\n#### Replay: %s\n\n<img width="320" alt="replay of %s" src="https://raw.githubusercontent.com/%s/evidence/%s">\n' \
      "$name" "$name" "$repo" "$path"
    printf '\nHash `%s`\n' "$(cat "${file%.gif}.hash")"
  done < <(find build/evidence/replays -name '*.gif' | sort)
}

publish() {
  local state sha images replays host link
  read -r state sha < <(gh api "repos/$repo/pulls/$pr" --jq '"\(.state) \(.head.sha)"')
  if [ "$state" != open ]; then
    echo "PR $pr is closed; nothing to publish."
    return
  fi
  sha="${HEAD_SHA:-$sha}"
  images=$(save_screenshots "$sha")
  replays=$(save_replays "$sha")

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
  comment "### Preview"$'\n\n'"$link"$'\n\n'"Commit \`${sha:0:7}\`, opened by CI in a browser as a first-time visitor:"$'\n'"$images"$'\n'"$replays"
}

remove() {
  local sha images
  if [ -n "${VERCEL_TOKEN:-}" ]; then
    remove_previews_except ""
  fi
  sha=$(gh api "repos/$repo/pulls/$pr" --jq .head.sha)
  # The screenshots and their names are kept from the comment that is being replaced. `sed G` puts a blank line
  # after each: without one, GitHub shows what follows an <img> line as plain text.
  images=$(gh api --paginate "repos/$repo/issues/$pr/comments" \
    --jq ".[] | select(.user.login == \"github-actions[bot]\" and (.body | startswith(\"$marker\"))) | .body" |
    grep -E '^(#### |<img |!\[|Hash )' | sed G || true)
  comment "### Preview"$'\n\n'"The PR is closed and its preview was deleted. Last commit \`${sha:0:7}\`:"$'\n\n'"$images"
}

# The worker file carries a build id, so a match proves that the address serves this exact build.
# Vercel can serve the previous build for a few seconds after a deploy, so this retries for about a minute.
wait_for_build() {
  local url="$1" deadline=$((SECONDS + 60))
  until curl -sSf --max-time 10 "$url/index.service.worker.js" | cmp -s - build/web/index.service.worker.js; do
    [ "$SECONDS" -lt "$deadline" ] || return 1
    sleep 3
  done
}

# Production of its own Vercel project, so the address never changes and needs no Vercel login.
staging() {
  local url="https://arpg-live-staging.vercel.app"
  vercel deploy build/web --project arpg-live-staging --create-if-missing --yes --prod \
    --meta "commit=$GITHUB_SHA" --json >/dev/null
  wait_for_build "$url" || { echo "$url does not serve this build" >&2; exit 1; }
  echo "url=$url" >> "$GITHUB_OUTPUT"
}

case "$action" in
  publish) publish ;;
  remove) remove ;;
  staging) staging ;;
  *) echo "Unknown action: $action" >&2; exit 2 ;;
esac
