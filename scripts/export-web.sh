#!/usr/bin/env bash
# Exports the web build and fails on any error. `task export:web` and `task measure` share it.
# Usage: scripts/export-web.sh <project> <folder>   the log is saved as <folder>.log
set -euo pipefail

project="$1"
# Absolute, because Godot reads a relative path from the project. `realpath -m` is not on macOS.
mkdir -p "$2"
out="$(cd "$2" && pwd)"

# Godot reuses converted scenes and does not repeat their errors.
rm -rf "$project/.godot/exported"
godot --headless --path "$project" --export-release Web "$out/index.html" 2>&1 | tee "$out.log"
# Godot leaves out what it cannot load, such as a missing script, and still exits with 0.
if grep 'ERROR:' "$out.log"; then
  echo 'The web export printed errors' >&2
  exit 1
fi
test -s "$out/index.pck"

# What makes it an app on a phone, which Godot's export does not offer: our manifest and icons.
app="$project/features/phone_app"
cp "$app/manifest.json" "$out/index.manifest.json"
cp "$app/icons/icon_180.png" "$out/index.apple-touch-icon.png"
cp "$app/icons/icon_192.png" "$out/index.192x192.png"
cp "$app/icons/icon_512.png" "$out/index.512x512.png"

# The loading page runs before the game, so it gets the texts of the game written into it.
page="$out/index.html"
texts="$project/features/language/texts.csv"
no_script=$(awk -F, '$1 == "NO_JAVASCRIPT" { sub(/\r$/, ""); print $2 "<br>" $3 }' "$texts")
sed -i.bak -e "/<!--TEXTS-->/{r $texts" -e 'd;}' -e "s|<!--NO_JAVASCRIPT-->|$no_script|" "$page"
rm "$page.bak"
grep -q '^TRY_AGAIN,' "$page"
grep -q 'JavaScript.<br>' "$page"

# Godot's service worker also keeps a failed answer, such as a server error, and would then never ask again.
# It also keeps only the address with `index.html`, so without the network the address people type did not open.
# A page that is not in the cache still comes from the network first.
worker="$out/index.service.worker.js"
sed -i.bak \
  -e 's/if (isCacheable) {/if (isCacheable \&\& response.ok) {/' \
  -e '/Try network if don.t have it in cache/{n;s/);$/).catch((error) => { if (!isNavigate) throw error; return cache.match(CACHED_FILES[0]).then(ensureCrossOriginIsolationHeaders); });/;}' \
  "$worker"
rm "$worker.bak"
grep -q 'isCacheable && response.ok' "$worker"
grep -q 'then(ensureCrossOriginIsolationHeaders)' "$worker"
