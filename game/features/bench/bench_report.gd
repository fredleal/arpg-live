class_name BenchReport
extends RefCounted
## Turns the rounds of `task bench` into one result per size, and results into the lines to print.
## A result is `{size: {hash, average, p95, slowest}}`; all but `hash` are `BenchStats.summary`.

const MEASURES: Array[String] = ["average", "p95", "slowest"]


## A round is `{size: {hash, average, p95, slowest}}` with plain numbers, one repetition each.
static func combine(rounds: Array[Dictionary]) -> Dictionary:
	var result := {}
	for size: String in rounds[0]:
		var entry := {"hash": rounds[0][size]["hash"]}
		for measure: String in MEASURES:
			var values := PackedFloat64Array()
			for each in rounds:
				values.append(each[size][measure])
			entry[measure] = BenchStats.summary(values)
		for each in rounds:
			if each[size]["hash"] != entry["hash"]:
				entry["hash"] = "differs between repetitions"
		result[size] = entry
	return result


## `{size: [measure]}`: the times that did not change beyond their noise, for `report.mjs`.
static func noise(base: Dictionary, current: Dictionary) -> Dictionary:
	var result := {}
	for size: String in current:
		if base.has(size):
			result[size] = MEASURES.filter(
				func(measure: String) -> bool:
					# A version from before `slowest` has no such number to compare.
					if not (base[size].has(measure) and current[size].has(measure)):
						return false
					return BenchStats.is_noise(base[size][measure], current[size][measure])
			)
	return result


static func single(result: Dictionary) -> PackedStringArray:
	var head := "   actors  average µs (spread)  p95 µs (spread)  slowest µs (spread)  state hash"
	var lines := PackedStringArray([head])
	for size: String in result:
		var entry: Dictionary = result[size]
		var times := MEASURES.map(func(each: String) -> String: return _time(entry[each]))
		var values: Array = [size] + times + [entry["hash"]]
		lines.append("%9s  %-19s  %-15s  %-19s  %s" % values)
	return lines


static func comparison(base: Dictionary, current: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	for size: String in current:
		lines.append("%s actors" % size)
		for measure: String in MEASURES:
			var before: Dictionary = base[size][measure]
			var after: Dictionary = current[size][measure]
			var values := [measure, _time(before), _time(after)]
			var verdict := BenchStats.verdict(before, after)
			lines.append("  %-7s  base %s µs  current %s µs  " % values + verdict)
		if base[size]["hash"] != current[size]["hash"]:
			lines.append("  The state hashes differ: the two versions did not do the same work.")
			lines.append("  base    %s" % base[size]["hash"])
		lines.append("  hash     %s" % current[size]["hash"])
	return lines


static func _time(summary: Dictionary) -> String:
	return "%.1f (%.1f)" % [summary["value"], summary["spread"]]
