#!/usr/bin/env bash
# Publishes or removes the temporary preview of a pull request (ADR 0012), or updates staging (ADR 0013).
# Usage: scripts/preview.sh publish|remove <pr-number>
#        scripts/preview.sh staging
#        scripts/preview.sh lab <branch>          publishes a version of the laboratory (ADR 0077)
#        scripts/preview.sh details <pr-number>   adds the pictures and the numbers to the comment of `publish`
#        Both publish only when the game changed. `publish` needs a checkout with the merge commit and its parents.
# Needs GH_TOKEN and GITHUB_REPOSITORY. VERCEL_TOKEN is optional: without it there is no preview URL.
set -euo pipefail
# Without it an error inside $(...) goes unnoticed, and two games that could not be read would look the same.
shopt -s inherit_errexit

action="$1"
pr="${2:-}"
repo="$GITHUB_REPOSITORY"
project="arpg-live-preview"
marker="<!-- pr-preview -->"
# In the comment until `details` replaces it, so that nobody waits for these to play.
pending="**Pictures and numbers:** CI is still making them; they will appear here."
# shellcheck source=scripts/save-file.sh
source "$(dirname "$0")/save-file.sh"
staging_url="https://arpg-live-staging.vercel.app"
production_url="https://fredleal.github.io/arpg-live/"
# How many scenes or replays the comment shows unfolded.
shown=6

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

# Names the game in a commit: the same name means the same web build, except for the commit written in it.
# It covers the files that the export reads, the tasks and the script that export, and the version of Godot.
# Only those tasks: the rest of Taskfile.yml changes often and never changes the build.
game_id() {
  local files tasks godot name
  files=$(git ls-tree -r "$1" -- game scripts/export-web.sh | grep -vE '\sgame/tests/unit/|\.md$')
  tasks=$(git show "$1:Taskfile.yml" | awk '/^  [a-z]/ { on = /^  export:(web|panel):/ } on' | grep .)
  for name in panel web; do
    grep -qx "  export:$name:" <<<"$tasks" || { echo "Taskfile.yml of $1 has no task export:$name" >&2; return 1; }
  done
  godot=$(git show "$1:.github/workflows/godot-build-web.yml" | grep -A 3 'setup-godot@' | grep 'version:')
  sha256sum <<<"$files$tasks$godot" | cut -c1-16
}

# Deploys build/web and prints what Vercel answers. Returns 3 when the daily limit of the free plan is reached;
# any other error stops the script.
deploy() {
  local errors output status=0
  errors=$(mktemp)
  output=$(vercel deploy build/web --yes --json "$@" 2>"$errors") || status=$?
  cat "$errors" >&2
  if [ "$status" != 0 ] && grep -q 'api-deployments-free-per-day' "$errors" <(echo "$output"); then
    return 3
  fi
  echo "$output"
  return "$status"
}

# The game that staging serves right now. Nothing if it does not say.
staging_game() {
  curl -sSf --max-time 10 "$staging_url/game.txt?$RANDOM" 2>/dev/null || true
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

# The comment of this script on the PR, if there is one.
read_comment() {
  gh api --paginate "repos/$repo/issues/$pr/comments" \
    --jq ".[] | select(.user.login == \"github-actions[bot]\" and (.body | startswith(\"$marker\"))) | .body"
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

# Puts one picture on the orphan branch `evidence`, so that it outlives the preview, and prints its `img` tag.
save_picture() { # <sha> <path under the commit> <file> <width> <alt text>
  local path="pr-$pr/$1/$2"
  # A re-run of the same commit keeps the first picture.
  if ! gh api "repos/$repo/contents/$path?ref=evidence" --silent 2>/dev/null; then
    # `set -e` is off inside $(...), so a failed upload needs its own exit.
    save_file evidence "$path" "test: screenshot of $5 in PR $pr at ${1:0:7}" "$3" || exit 1
  fi
  echo "<img width=\"$4\" alt=\"$5\" src=\"https://raw.githubusercontent.com/$repo/evidence/$path\">"
}

# The wide and the upright screenshot of one scene, side by side.
save_scene() { # <sha> <scene> <heading>
  local url_name wide upright
  url_name=$(jq -rn --arg name "$2" '$name | @uri')
  # Widths that fit next to each other in a comment; at full size the upright one drops below.
  wide=$(save_picture "$1" "$url_name.png" "build/evidence/$2.png" 600 "$2") || exit 1
  upright=$(save_picture "$1" "upright/$url_name.png" "build/evidence/upright/$2.png" 190 "$2 upright") || exit 1
  printf '\n#### %s\n\n%s %s\n' "$3" "$wide" "$upright"
}

# What `task screens:compare` found: the scenes that changed most first, then the new ones, and only the names of the
# others.
save_changes() { # <sha> <result.json>
  local scene shares url_name picture names
  [ "$(jq '.changed | length' "$2")" != 0 ] || printf '\nNo scene looks different from the base.\n'
  while IFS=$'\t' read -r scene shares; do
    url_name=$(jq -rn --arg name "$scene" '$name | @uri')
    picture=$(save_picture "$1" "changes/$url_name.png" "$(dirname "$2")/$scene.png" 900 "$scene: before, after, difference") || exit 1
    printf '\n#### Changed: %s (%s of the pixels)\n\n%s\n' "$scene" "$shares" "$picture"
  done < <(jq -r '.changed | sort_by(-([.shares[]] | max))[] | [.scene, .text] | @tsv' "$2")
  while IFS= read -r scene; do
    save_scene "$1" "$scene" "New: $scene"
  done < <(jq -r '.new[]' "$2")
  names=$(jq -r '.gone | join(", ")' "$2")
  [ -z "$names" ] || printf '\n#### Gone: %s\n' "$names"
  names=$(jq -r '.same | join(", ")' "$2")
  [ -z "$names" ] || printf '\n#### Unchanged: %s\n' "$names"
  # Screens of the web build that the comparison does not open: the loading page and the ones in Portuguese.
  while IFS= read -r scene; do
    save_scene "$1" "$scene" "Not compared: $scene"
  done < <(comm -13 <(jq -r '(.changed[].scene), .new[], .same[]' "$2" | sort) <(pictured_scenes))
}

pictured_scenes() {
  find build/evidence -maxdepth 1 -name '*.png' -exec basename {} .png \; | sort
}

# The scenes that the pull request adds or edits, by their own file or by the script they use, and those that its
# description names in a line `Pictures: a, b`.
# Only names that CI pictured count, so nothing else of the description reaches a command.
own_scenes() {
  local body edited
  body=$(gh api "repos/$repo/pulls/$pr" --jq '.body // ""')
  edited=$(git diff --name-only --diff-filter=AMR HEAD^1 HEAD -- game/tests/scenes)
  {
    sed -E 's|.*/||; s|\.[a-z.]+$||' <<<"$edited"
    # `|| true`: no script was edited, or no scene uses it.
    sed -n 's|^game/\(.*\.gd\)$|res://\1"|p' <<<"$edited" |
      { grep -rlFf - --include='*.tscn' game/tests/scenes || true; } | sed 's|.*/||; s|\.tscn$||'
    sed -nE 's/^Pictures: *//p' <<<"$body" | tr ',' '\n' | tr -d ' `\r'
  } | sort -u | comm -12 - <(pictured_scenes)
}

# Prints the Markdown of the screenshots: what changed, or the scenes of the pull request when there is no comparison.
save_screenshots() {
  local sha="$1" scenes scene result=build/screens/changes/result.json
  ensure_branch evidence "Screenshots posted by CI on pull requests." "chore: start evidence branch"
  if [ -f "$result" ]; then
    save_changes "$sha" "$result"
    return
  fi
  # Only a pull request into `night` goes without the comparison on purpose.
  [ "$2" = night ] || printf '\n**The comparison with the base did not run.** Its job in the run below says why.\n'
  scenes=$(own_scenes)
  if [ -z "$scenes" ]; then
    printf '\n**No pictures:** this pull request edits no test scene. A line `Pictures: boss, marks` in its description shows those. '
  else
    printf '\n**Pictures** of the scenes that this pull request edits or names, not compared with the base. '
  fi
  printf 'All of them are in the files of [this run](https://github.com/%s/actions/runs/%s).\n' "$repo" "${GITHUB_RUN_ID:-}"
  # Read line by line, so a name with a space stays whole.
  while IFS= read -r scene; do
    [ -z "$scene" ] || save_scene "$sha" "$scene" "$scene"
  done <<<"$scenes"
}

# Keeps the comment short: folds what comes after the first pictures, and from the unchanged scenes on.
fold() { # <title>
  awk -v shown="$shown" -v title="$1" '
    /^#### / { count++ }
    !folded && (count > shown || /^#### (Unchanged|Not compared)/) {
      print "\n<details><summary>" title "</summary>\n"; folded = 1
    }
    { print }
    END { if (folded) print "\n</details>" }'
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

# Prints the Markdown with the link to play. A preview also leaves a hidden line for the next run: its address, game
# and commit. $1 is the commit of the PR and $2 the branch it goes into.
play_link() {
  local sha="$1" base="$2" game base_game served old_host old_game old_sha
  game=$(game_id HEAD)
  base_game=$(game_id HEAD^1)
  served=$(staging_game)
  read -r old_host old_game old_sha < <(read_comment | sed -nE 's/^<!-- preview (\S+) (\S+) (\S+) -->\r?$/\1 \2 \3/p') || true

  if [ "$game" = "$base_game" ] && [ "$base" = main ]; then
    remove_previews_except ""
    echo "**This pull request does not change the game.** Play it at the [published address]($production_url)."
  elif [ "$game" = "$base_game" ] && [ "$game" = "$served" ]; then
    remove_previews_except ""
    echo "**This pull request does not change the game.** Play it on [staging]($staging_url), which has the same game."
  elif [ "$game" = "$base_game" ] && [ -z "$served" ]; then
    remove_previews_except ""
    echo "**This pull request does not change the game.** This comment could not check whether [staging]($staging_url) has the same game: staging did not answer."
  elif [ "$game" = "$base_game" ]; then
    remove_previews_except ""
    echo "**This pull request does not change the game.** [Staging]($staging_url) had another version when this was written, probably an older one: it is still updating, or Vercel refused its last update."
  elif [ "$game" = "$served" ]; then
    remove_previews_except ""
    echo "**[Play this version on staging]($staging_url)**: it has the same game."
  elif [ "$game" = "$old_game" ]; then
    echo "**[Play this version](https://$old_host)** (temporary, deleted when the PR closes). It was made from commit \`${old_sha:0:7}\`, and the game has not changed since."
    echo "<!-- preview $old_host $old_game $old_sha -->"
  else
    new_preview "$sha" "$game" "$old_host" "$old_game" "$old_sha"
  fi
}

# Deploys and prints the link. At the daily limit it keeps the old preview and says that it is out of date.
new_preview() {
  local sha="$1" game="$2" old_host="$3" old_game="$4" old_sha="$5" answer host status=0
  ensure_project
  answer=$(deploy --project "$project" --environment preview --meta "pr=$pr" --meta "commit=$sha") || status=$?
  if [ "$status" = 3 ]; then
    echo "::warning::Vercel allows no more deployments for now, so there is no new preview." >&2
    if [ -n "$old_host" ]; then
      echo "**Out of date:** [play the version of commit \`${old_sha:0:7}\`](https://$old_host). Vercel allows no more deployments for now. The pictures below are of the new version."
      echo "<!-- preview $old_host $old_game $old_sha -->"
    else
      echo "**No link to play:** Vercel allows no more deployments for now. Later, run the \`preview\` job again."
    fi
    return
  fi
  [ "$status" = 0 ] || return "$status"
  host=$(jq -rs '[.. | strings | select(test("^(https://)?[a-z0-9-]+\\.vercel\\.app/?$"))][0] // empty | sub("^https://"; "") | sub("/$"; "")' <<<"$answer")
  [ -n "$host" ] || { echo "Vercel returned no preview URL" >&2; return 1; }
  remove_previews_except "$host"
  echo "**[Play this version](https://$host)** (temporary, deleted when the PR closes), made from commit \`${sha:0:7}\`."
  echo "<!-- preview $host $game $sha -->"
}

publish() {
  local state sha base link
  read -r state sha base < <(gh api "repos/$repo/pulls/$pr" --jq '"\(.state) \(.head.sha) \(.base.ref)"')
  if [ "$state" != open ]; then
    echo "PR $pr is closed; nothing to publish."
    return
  fi
  sha="${HEAD_SHA:-$sha}"
  if [ -n "${VERCEL_TOKEN:-}" ]; then
    link=$(play_link "$sha" "$base")
  else
    link="No preview URL: the \`VERCEL_TOKEN\` secret is not set."
  fi
  comment "### Preview"$'\n\n'"$link"$'\n\n'"Commit \`${sha:0:7}\`, opened by CI in a browser as a first-time visitor."$'\n\n'"$pending"
}

# Puts the pictures and the numbers in the comment about the same commit. The jobs that make them may have failed.
details() {
  local body base numbers images replays
  body=$(read_comment)
  if [[ "$body" != *"$pending"* || "$body" != *"Commit \`${HEAD_SHA:0:7}\`"* ]]; then
    echo "The comment is about another commit or has its details; nothing to add."
    return
  fi
  base=$(gh api "repos/$repo/pulls/$pr" --jq .base.ref)
  images=$(save_screenshots "$HEAD_SHA" "$base" | fold "More scenes")
  replays=$(save_replays "$HEAD_SHA" | fold "More replays")
  numbers=$(cat build/metrics-out/comment.md 2>/dev/null ||
    echo "**Numbers:** not measured; see the \`metrics\` job of this run.")
  body="${body#"$marker"$'\n'}"
  comment "${body/"$pending"/"$numbers"$'\n'"$images"$'\n'"$replays"}"
}

remove() {
  local sha images
  if [ -n "${VERCEL_TOKEN:-}" ]; then
    remove_previews_except ""
  fi
  sha=$(gh api "repos/$repo/pulls/$pr" --jq .head.sha)
  # The unfolded screenshots and their names are kept from the comment that is being replaced. `sed G` puts a blank line
  # after each: without one, GitHub shows what follows an <img> line as plain text.
  images=$(read_comment | sed '/^<details>/,/^<\/details>/d' | grep -E '^(#### |<img |!\[|Hash )' | sed G || true)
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
# At the daily limit it keeps the old game, and the next push to `develop` tries again.
staging() {
  local game status=0
  echo "url=$staging_url" >> "$GITHUB_OUTPUT"
  game=$(game_id HEAD)
  if [ "$game" = "$(staging_game)" ]; then
    echo "Staging already has this game; nothing to publish."
    return
  fi
  echo "$game" > build/web/game.txt
  deploy --project arpg-live-staging --create-if-missing --prod --meta "commit=$GITHUB_SHA" >/dev/null || status=$?
  if [ "$status" = 3 ]; then
    echo "::warning::Vercel allows no more deployments for now: staging still has an older game."
    return
  fi
  [ "$status" = 0 ] || return "$status"
  wait_for_build "$staging_url" || { echo "$staging_url does not serve this build" >&2; exit 1; }
}

# A version of the laboratory (ADR 0077) has its own Vercel project, so its address never changes, and its saved games
# never mix with those of the main game.
lab() {
  local branch="$1" name url
  name="${branch#lab/}"
  if [ "$name" = "$branch" ] || ! [[ "$name" =~ ^[a-z0-9][a-z0-9-]{0,30}$ ]]; then
    echo "A branch of the laboratory is lab/<name>, with small letters, digits and dashes: $branch" >&2
    return 1
  fi
  url="https://arpg-live-lab-$name.vercel.app"
  deploy --project "arpg-live-lab-$name" --create-if-missing --prod --meta "commit=${GITHUB_SHA:-}" >/dev/null
  wait_for_build "$url" || { echo "$url does not serve this build" >&2; return 1; }
  echo "Play it at $url" | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
}

case "$action" in
  publish) publish ;;
  details) details ;;
  remove) remove ;;
  staging) staging ;;
  lab) lab "$pr" ;;
  *) echo "Unknown action: $action" >&2; exit 2 ;;
esac
