class_name BenchStats
extends RefCounted
## The repetitions of `task bench`: their spread and the comparison of two versions.
## Times are in microseconds.

## The clock counts whole microseconds, so a smaller difference cannot be seen.
const CLOCK_STEP := 1.0


## One `value` for several repetitions, and their `spread`: the highest minus the lowest.
static func summary(repetitions: PackedFloat64Array) -> Dictionary:
	var sorted := repetitions.duplicate()
	sorted.sort()
	return {"value": Stats.average(sorted), "spread": sorted[-1] - sorted[0]}


## Compares two summaries. A difference within the spread of either one is noise.
static func verdict(base: Dictionary, current: Dictionary) -> String:
	var difference: float = current["value"] - base["value"]
	var noise := maxf(CLOCK_STEP, maxf(base["spread"], current["spread"]))
	if absf(difference) <= noise:
		return "no measurable change"
	var percent: float = 100.0 * difference / base["value"]
	return "%+.1f%%, %s" % [percent, "slower" if difference > 0 else "faster"]
