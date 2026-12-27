class_name SaveTimes
extends RefCounted
## Reads a part of the save that holds a time in ticks for each seed (`PlayerSave`).


static func read(data: Dictionary, part: String, check: DataCheck) -> Dictionary[int, int]:
	var times: Dictionary[int, int] = {}
	var value: Variant = data.get(part, {})
	if not value is Dictionary:
		check.fail("save", "'%s' must be an object" % part)
		return times
	for key: String in value:
		var ticks := check.integer(value, key, part)
		if not key.is_valid_int() or ticks < 1:
			check.fail(part, "'%s' must be a seed with 1 tick or more" % key)
		times[key.to_int()] = ticks
	return times
