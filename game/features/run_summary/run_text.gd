class_name RunText
extends Object
## The numbers of a run in words. `FOE_<KIND>` in `texts.csv` names a kind of enemy.


## Minutes, seconds and tenths, such as "1:05.5".
static func time(of_ticks: int) -> String:
	var tenths := of_ticks * 10 / Simulation.TICKS_PER_SECOND
	return "%d:%02d.%d" % [tenths / 600, tenths / 10 % 60, tenths % 10]


static func kind(name: String) -> String:
	return TranslationServer.translate("FOE_" + name.to_upper())


## Such as "Grunt 5, Archer 2".
static func defeated(counts: Dictionary[String, int]) -> String:
	var parts := PackedStringArray()
	for name: String in counts:
		parts.append("%s %d" % [kind(name), counts[name]])
	return ", ".join(parts) if parts else "0"
