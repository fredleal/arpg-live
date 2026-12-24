class_name Situation
extends RefCounted
## A moment of a game as one text to paste somewhere: a recording, with a `situation` part first
## that a person can read. The format is in `docs/recordings.md`.

const FORMAT := 1
## The most characters of a GitHub issue.
const ISSUE_LIMIT := 65_536
## A longer text is refused before it is parsed.
const MAX_LENGTH := 4_000_000
const ORDERS: Array[String] = ["none", "move", "attack"]


## `about` has the `version` of the game and the `scene`.
static func write(recording: Dictionary, simulation: Simulation, about: Dictionary) -> String:
	var situation := {"format": FORMAT, "summary": _summary(simulation)}
	situation.merge(about)
	situation["hash"] = StateHash.of(simulation)
	var lines: Array = recording["commands"].map(_command_line)
	var text := _document(situation, recording, _list(lines))
	if text.length() > ISSUE_LIMIT:
		var short: Array = lines.map(JSON.parse_string)
		text = _document(situation, recording, JSON.stringify(CommandPack.pack(short)))
	return text


## Returns `recording`, `hash` and `version`. With problems in `check`, do not use them.
static func read(text: String, check: DataCheck) -> Dictionary:
	var json := JSON.new()
	if text.length() > MAX_LENGTH:
		check.fail("situation", "the text is too long")
	elif json.parse(text) != OK or not json.data is Dictionary:
		check.fail("situation", "not a JSON object: was the whole text copied?")
	else:
		return _read_parts(json.data, check)
	return {}


static func _read_parts(data: Dictionary, check: DataCheck) -> Dictionary:
	check.object(data, "text", ["situation"], Recording.KEYS + RunData.OPTIONAL_KEYS + ["name"])
	var about := check.object(
		data.get("situation", {}), "situation", ["format", "hash"], ["summary", "version", "scene"]
	)
	if about.has("format") and check.integer(about, "format", "situation") != FORMAT:
		check.fail("situation", "unknown format %s" % str(about["format"]))
	var recording := data.duplicate()
	recording.erase("situation")
	recording.erase("name")
	if check.errors.is_empty():
		Recording.read(recording, check)
	var version := str(about.get("version", "?"))
	return {"recording": recording, "hash": str(about.get("hash")), "version": version}


static func _summary(simulation: Simulation) -> Array[String]:
	var summary: Array[String] = ["tick %d" % simulation.tick_count]
	for each: SimActor in simulation.actors():
		var values := [each.id, each.position.x, each.position.y]
		values += [each.health.current, each.health.maximum, ORDERS[each.order]]
		summary.append("actor %d: position (%.2f, %.2f), health %d/%d, order %s" % values)
	return summary


## One actor and one command per line: readable, and small.
static func _document(situation: Dictionary, recording: Dictionary, commands: String) -> String:
	var parts := PackedStringArray()
	parts.append('"situation": ' + JSON.stringify(situation, "  ", false))
	parts.append('"name": "A copied situation"')
	for key: String in ["seed", "bounds", "developer", "ticks"]:
		if recording.has(key):
			parts.append('"%s": %s' % [key, JSON.stringify(recording[key], "", false, true)])
	var actor_line := func(actor: Dictionary) -> String: return _exact(actor)
	parts.append('"actors": ' + _list(recording["actors"].map(actor_line)))
	parts.append('"commands": ' + commands)
	return "{\n%s\n}\n" % ",\n".join(parts)


static func _list(lines: Array) -> String:
	return "[]" if lines.is_empty() else "[\n  %s\n]" % ",\n  ".join(PackedStringArray(lines))


static func _exact(data: Dictionary) -> String:
	return JSON.stringify(data, "", false, true)


## A destination is a pair of 32-bit floats: its shortest digits are enough, and much shorter.
static func _command_line(command: Dictionary) -> String:
	for key: String in ["move", "teleport"]:
		if command.has(key):
			var short := command.duplicate()
			short[key] = command[key].map(_shortest)
			return JSON.stringify(short, "", false)
	return _exact(command)


## The number with the fewest decimals that is the same 32-bit float.
static func _shortest(value: float) -> float:
	var stored := Vector2(value, 0).x
	for decimals in 12:
		var short := String.num(value, decimals).to_float()
		if Vector2(short, 0).x == stored:
			return short
	return value
