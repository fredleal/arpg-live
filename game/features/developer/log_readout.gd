class_name LogReadout
extends Label
## The last lines of a `RunLog` and how many errors there were, in the developer panel.

const LINES := 3


func present(history: RunLog) -> void:
	var lines := PackedStringArray(["Errors: %d" % history.error_count()])
	lines.append_array(_last(history.errors()))
	lines.append_array(_last(history.events()))
	text = "\n".join(lines)


static func _last(lines: PackedStringArray) -> PackedStringArray:
	return lines.slice(maxi(lines.size() - LINES, 0))
