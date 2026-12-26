#!/usr/bin/env bash
# `task balance` (docs/simulate.md): plays the variants in one Godot per processor, each with its
# share of the seeds, and adds up the wins into build/balance/table.md.
# Arguments: the game folder, the first seed and the number of dungeons.
set -euo pipefail
game=$1 seed=$2 dungeons=$3
out=build/balance
parts=$(nproc 2>/dev/null || sysctl -n hw.ncpu)

[[ $dungeons =~ ^[1-9][0-9]*$ ]] || { echo "DUNGEONS must be a whole number above 0" >&2; exit 1; }
rm -rf "$out"
mkdir -p "$out"
pids=()
for ((part = 0; part < parts; part++)); do
	godot --headless --path "$game" -s res://features/simulate/balance.gd \
		-- "$seed" "$dungeons" "$part" "$parts" >"$out/part-$part.log" 2>&1 &
	pids+=($!)
done
failed=0
for pid in "${pids[@]}"; do
	wait "$pid" || failed=1
done
# A script error does not stop Godot, so it fails the task here.
if ((failed)) || grep -q 'SCRIPT ERROR' "$out"/part-*.log; then
	cat "$out"/part-*.log >&2
	exit 1
fi
{
	echo "Dungeons won of $dungeons by the careful robot, from seed $seed."
	echo
	echo "| Change | Wins | Against as it is |"
	echo "| --- | --- | --- |"
	awk -F'\t' '$1 == "wins" { name[$2] = $3; won[$2] += $4; if ($2 + 0 > last) last = $2 + 0 }
		END { for (i = 0; i <= last; i++) printf "| %s | %d | %+d |\n", name[i], won[i], won[i] - won[0] }' \
		"$out"/part-*.log
} | tee "$out/table.md"
