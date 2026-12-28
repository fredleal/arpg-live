class_name MarkData
extends RefCounted
## The mark of an elite (`EliteMark`) as plain data, in both directions.


## Leaves `stats` without a mark when `data` has none.
static func read_into(stats: ActorStats, data: Dictionary, where: String, check: DataCheck) -> void:
	if data.has("mark"):
		stats.mark = _read(data["mark"], where + " mark", check)


static func write_into(stats: ActorStats, data: Dictionary) -> void:
	if stats.mark != null:
		data["mark"] = {
			"title": stats.mark.title,
			"size": stats.mark.size,
			"tint": stats.mark.tint.to_html(false),
		}


static func _read(value: Variant, where: String, check: DataCheck) -> EliteMark:
	var data := check.object(value, where, ["title", "size", "tint"], [])
	var mark := EliteMark.new()
	mark.title = check.text(data, "title", where)
	mark.size = check.number(data, "size", where)
	check.at_least(data, "size", 0, where)
	var tint := check.text(data, "tint", where)
	if data.has("tint") and not Color.html_is_valid(tint):
		check.fail(where, "'tint' must be a color, such as 'ff8800'")
	else:
		mark.tint = Color.from_string(tint, Color.WHITE)
	return mark
