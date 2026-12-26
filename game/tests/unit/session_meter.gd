class_name SessionMeter
extends RefCounted
## What the engine holds at one moment of a long session, and what grew since the session began.

## The first dungeons load scenes and fill caches that later ones use again.
const WARM_UP := 2
## How much each may grow after the warm up. Nodes and orphans not at all.
const MARGINS: Dictionary[String, int] = {
	"nodes": 0, "orphans": 0, "objects": 30, "resources": 10, "kilobytes": 2048
}


static func now() -> Dictionary:
	return {
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"kilobytes": int(OS.get_static_memory_usage() / 1024.0),
	}


## A line for each number that ends higher than it was after the warm up, by more than its margin.
static func grown(rows: Array[Dictionary]) -> PackedStringArray:
	var found := PackedStringArray()
	var base := rows[WARM_UP]
	for key: String in MARGINS:
		var more: int = rows[-1][key] - base[key]
		if more > MARGINS[key]:
			found.append("%s grew by %d" % [key, more])
	return found


static func table(rows: Array[Dictionary]) -> String:
	var lines := PackedStringArray(["dungeon | " + " | ".join(MARGINS.keys())])
	for index in rows.size():
		var values := PackedStringArray()
		for key: String in MARGINS:
			values.append(str(rows[index][key]))
		lines.append("%d | %s" % [index + 1, " | ".join(values)])
	return "\n".join(lines)
