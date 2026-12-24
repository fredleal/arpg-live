class_name BenchStats
extends RefCounted
## The statistics of `task bench`: average, 95th percentile, spread and the comparison of two
## versions. Times are in microseconds.

## The clock counts whole microseconds, so a smaller difference cannot be seen.
const CLOCK_STEP := 1.0


static func average(values: PackedFloat64Array) -> float:
	var sum := 0.0
	for value in values:
		sum += value
	return sum / values.size()


## Nearest rank: the smallest value that at least 95 % of them do not exceed.
static func percentile_95(values: PackedFloat64Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[ceili(sorted.size() * 95 / 100.0) - 1]


## One `value` for several repetitions, and their `spread`: the highest minus the lowest.
static func summary(repetitions: PackedFloat64Array) -> Dictionary:
	var sorted := repetitions.duplicate()
	sorted.sort()
	return {"value": average(sorted), "spread": sorted[-1] - sorted[0]}


## Compares two summaries. A difference within the spread of either one is noise.
static func verdict(base: Dictionary, current: Dictionary) -> String:
	var difference: float = current["value"] - base["value"]
	var noise := maxf(CLOCK_STEP, maxf(base["spread"], current["spread"]))
	if absf(difference) <= noise:
		return "no measurable change"
	var percent: float = 100.0 * difference / base["value"]
	return "%+.1f%%, %s" % [percent, "slower" if difference > 0 else "faster"]
