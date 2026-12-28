class_name ClassSave
extends RefCounted
## Where each class keeps what is its own: the progress and the kept run. The warrior has the files
## from before the classes, so that nothing has to be moved. Options stay in the warrior's file.


## `base` is the file of the warrior. "" stays "": nothing is kept.
static func path(base: String, id: String) -> String:
	if base.is_empty() or id.is_empty() or id == HeroClasses.WARRIOR:
		return base
	return "%s_%s.%s" % [base.get_basename(), id, base.get_extension()]


## Forgets the items, the times and the opened skills of the class. The options stay.
static func erase(base: String, id: String) -> void:
	var fresh := PlayerSave.new()
	fresh.options = PlayerSave.load_file(path(base, id)).options
	fresh.options.erase(SkillLocks.OPTION)
	fresh.save_file(path(base, id))
