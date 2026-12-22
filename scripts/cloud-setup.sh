#!/usr/bin/env bash
# Setup script for the Claude Code cloud environment (docs/setup.md, Phase 5).
# Paste it into the environment's "Setup script" field and keep that copy equal to this file.
# It runs as root on Ubuntu 24.04. Runs over about five minutes are not cached, so it downloads in
# parallel and extracts only the export templates that this project uses.
set -euo pipefail

# Keep in step with ADR 0001, Taskfile.yml and the workflows.
GODOT=4.8-stable
TASK=3.55.0
GDTOOLKIT=4.8.0

BIN="${BIN:-/usr/local/bin}"
TEMPLATES="${TEMPLATES:-$HOME/.local/share/godot/export_templates}/${GODOT/-/.}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

godot_url="https://github.com/godotengine/godot/releases/download/$GODOT"
task_url="https://github.com/go-task/task/releases/download/v$TASK"
get() { curl -sSfL --retry 3 -O "$1"; }

pids=()
get "$godot_url/Godot_v${GODOT}_linux.x86_64.zip" & pids+=($!)
get "$godot_url/Godot_v${GODOT}_export_templates.tpz" & pids+=($!)
get "$godot_url/SHA512-SUMS.txt" & pids+=($!)
get "$task_url/task_linux_amd64.tar.gz" & pids+=($!)
get "$task_url/task_checksums.txt" & pids+=($!)
for pid in "${pids[@]}"; do wait "$pid"; done

sha512sum --check --ignore-missing --strict SHA512-SUMS.txt
sha256sum --check --ignore-missing --strict task_checksums.txt

mkdir -p "$BIN" "$TEMPLATES"
unzip -q "Godot_v${GODOT}_linux.x86_64.zip"
install -m 755 "Godot_v${GODOT}_linux.x86_64" "$BIN/godot"
unzip -qjo "Godot_v${GODOT}_export_templates.tpz" templates/version.txt \
  'templates/linux_*.x86_64' 'templates/windows_*_x86_64*.exe' 'templates/web_*.zip' -d "$TEMPLATES"
tar xzf task_linux_amd64.tar.gz -C "$BIN" task

if [ -z "${SKIP_PYTHON:-}" ]; then
  pip install --quiet --break-system-packages --root-user-action=ignore "gdtoolkit==$GDTOOLKIT"
fi

"$BIN/godot" --headless --version
"$BIN/task" --version
