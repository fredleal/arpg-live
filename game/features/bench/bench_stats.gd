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


## A difference between two summaries within the spread of either one is noise. This is the only
## place with that rule: reports read its answers.
static func is_noise(base: Dictionary, current: Dictionary) -> bool:
	var spread := maxf(base["spread"], current["spread"])
	return absf(current["value"] - base["value"]) <= maxf(CLOCK_STEP, spread)


## Compares two summaries in words.
static func verdict(base: Dictionary, current: Dictionary) -> String:
	if is_noise(base, current):
		return "no measurable change"
	var difference: float = current["value"] - base["value"]
	var percent: float = 100.0 * difference / base["value"]
	return "%+.1f%%, %s" % [percent, "slower" if difference > 0 else "faster"]
