class_name Stats
extends RefCounted
## The statistics of measured times, shared by `task bench` and the developer panel.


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
