#!/usr/bin/env bash
# The dungeons of `task simulate` (docs/simulate.md): plays them in one Godot per processor, each with
# its part of the seeds, and then reports them all together.
# Arguments: the game folder, the first seed, the number of dungeons, the output folder and the robot.
set -euo pipefail
game=$1 seed=$2 dungeons=$3 out=$4 robot=$5
parts=$(nproc 2>/dev/null || sysctl -n hw.ncpu)

[[ $dungeons =~ ^[1-9][0-9]*$ ]] || { echo "The dungeons of the $robot robot must be a whole number above 0, not '$dungeons'" >&2; exit 1; }
((parts <= dungeons)) || parts=$dungeons

play() {
	godot --headless --path "$game" -s res://features/simulate/simulate_dungeons.gd \
		-- "$seed" "$dungeons" "$out" "$robot" "$@" 2>&1
}

mkdir -p "$out"
rm -f "$out/dungeons-$robot"*.log
pids=()
for ((part = 0; part < parts; part++)); do
	play part "$part" "$parts" >"$out/dungeons-$robot-$part.log" &
	pids+=($!)
done
failed=0
for pid in "${pids[@]}"; do
	wait "$pid" || failed=1
done
# A script error does not stop Godot, so it fails the task here.
if ((failed)) || grep -q 'SCRIPT ERROR' "$out/dungeons-$robot"-*.log; then
	cat "$out/dungeons-$robot"-*.log >&2
	exit 1
fi
play sum "$parts" | tee "$out/dungeons-$robot.log"
if grep -q 'SCRIPT ERROR' "$out/dungeons-$robot.log"; then
	exit 1
fi

# The report of the careful robot comes with that of walking alone, on the same dungeons.
if [[ $robot == careful ]]; then
	exec "$0" "$game" "$seed" "$dungeons" "$out" walking
fi
