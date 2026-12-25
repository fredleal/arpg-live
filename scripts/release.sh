#!/usr/bin/env bash
# Versions and release pages (docs/release.md). Run it through the `release:` tasks.
# Usage: scripts/release.sh check                  fails if the version of the game already has a tag
#        scripts/release.sh notes <ref> [version]  writes build/release/page.md and version.txt
#        scripts/release.sh publish                creates the tag and the release, unless the release exists.
#                                                  Needs GH_TOKEN, GITHUB_REPOSITORY and GITHUB_SHA.
set -euo pipefail
shopt -s inherit_errexit

out=build/release

version_of() { # <ref>
  local version
  version=$(git show "$1:game/project.godot" | sed -nE 's/^config\/version="(.*)"$/\1/p')
  if ! [[ "$version" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    echo "game/project.godot needs application/config/version as major.minor.patch, not \"$version\"" >&2
    return 1
  fi
  echo "$version"
}

check() {
  local version tags
  version=$(version_of HEAD)
  tags=$(git ls-remote --tags origin "refs/tags/v$version")
  if [ -n "$tags" ]; then
    echo "::error::Version $version is already released: raise application/config/version in game/project.godot."
    exit 1
  fi
  echo "Version $version has no tag yet"
}

# The highest version below this one among the tags that this commit contains.
last_version() { # <ref> <version>
  { git tag --merged "$1" --list 'v*' | sed -nE 's/^v([0-9]+\.[0-9]+\.[0-9]+)$/\1/p'; echo "$2"; } |
    sort -uV | awk -v current="$2" '$0 == current { print last; exit } { last = $0 }'
}

# Commits older than `task measure` have no numbers. From then on, a failed measurement fails the release.
measurable() { # <ref>
  git show "$1:Taskfile.yml" | grep -q '^  measure:$'
}

measure() { # <ref> <tag of the last version, or nothing>
  rm -rf build/head
  git worktree prune
  git worktree add --quiet --detach build/head "$1"
  if [ -n "$2" ] && measurable "$2"; then
    scripts/metrics.sh versions "$2" build/head
    cp build/base/build/metrics.json "$out/base.json"
  else
    task --dir build/head measure
  fi
  cp build/head/build/metrics.json "$out/head.json"
  # After `bench BASE=...` it has both versions.
  [ ! -f build/head/build/bench/result.json ] || cp build/head/build/bench/result.json "$out/bench.json"
}

# The numbers of the merges since the last version, from the branch `metrics`.
merges() { # <range>
  local branch commit file
  branch=$(git ls-remote --heads origin metrics)
  [ -n "$branch" ] || return 0
  git fetch --quiet origin metrics
  git archive FETCH_HEAD | tar x -C "$out" --wildcards 'merges*' 2>/dev/null || return 0
  commit=$(git rev-list "$1")
  for file in "$out"/merges/*.json; do
    [[ "$commit" == *"$(basename "$file" .json | cut -d- -f2)"* ]] || rm "$file"
  done
}

notes() { # <ref> [version]
  local ref version last range tag=""
  ref=$(git rev-parse --verify "$1^{commit}")
  version="${2:-}"
  [ -n "$version" ] || version=$(version_of "$ref")
  last=$(last_version "$ref" "$version")
  range="$ref"
  if [ -n "$last" ]; then
    tag="v$last"
    range="$tag..$ref"
  fi
  rm -rf "$out"
  mkdir -p "$out"
  git log --format='%x1e%s%x1f%b' "$range" >"$out/log.txt"
  if measurable "$ref"; then
    measure "$ref" "$tag"
    [ ! -f "$out/base.json" ] || merges "$range"
  fi
  node tools/release/page.mjs "$out" "$version" "$last" >"$out/page.md"
  echo "$version" >"$out/version.txt"
  cat "$out/page.md"
}

publish() {
  local version tagged found
  version=$(cat "$out/version.txt")
  # A tag made by hand is kept, but only on this commit. Another commit with a released version must not pass.
  tagged=$(git ls-remote --tags origin "refs/tags/v$version" "refs/tags/v$version^{}" | tail -n 1 | cut -f1)
  if [ -n "$tagged" ] && [ "$tagged" != "$GITHUB_SHA" ]; then
    echo "::error::The tag v$version is on $tagged, not on $GITHUB_SHA, so it got no release."
    exit 1
  fi
  if found=$(gh api "repos/$GITHUB_REPOSITORY/releases/tags/v$version" --silent 2>&1); then
    echo "The release v$version exists: nothing to do"
    return
  fi
  if [[ "$found" != *"HTTP 404"* ]]; then
    echo "$found" >&2
    exit 1
  fi
  gh api "repos/$GITHUB_REPOSITORY/releases" -f tag_name="v$version" -f target_commitish="$GITHUB_SHA" \
    -f name="v$version" -F body="@$out/page.md" --silent
  echo "Released v$version"
}

case "${1:-}" in
  check) check ;;
  notes) notes "$2" "${3:-}" ;;
  publish) publish ;;
  *) echo "Usage: $0 check | notes <ref> [version] | publish" >&2; exit 2 ;;
esac
