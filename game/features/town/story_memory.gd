class_name StoryMemory
## What happened to the player, for the story: the last run that ended and whether the demon has
## spoken. Both are options in the warrior's file of `PlayerSave`. Without a path nothing is kept.

const FIRST := "first"
const DEATH := "death"
const WIN := "win"
const LAST := "story_last"
const DEMON_SPOKE := "demon_spoke"


## A run was won or lost.
static func end_run(path: String, result: Outcome.Result) -> void:
	if not path.is_empty():
		var moment_now := WIN if result == Outcome.Result.WON else DEATH
		PlayerSave.keep_option(LAST, moment_now, path)


static func moment(path: String) -> String:
	if path.is_empty():
		return FIRST
	return str(PlayerSave.load_file(path).options.get(LAST, FIRST))


## Whether the demon speaks now: after the first death, and only the first time it is asked then.
static func take_demon_line(path: String) -> bool:
	if moment(path) != DEATH or PlayerSave.load_file(path).options.get(DEMON_SPOKE) == true:
		return false
	PlayerSave.keep_option(DEMON_SPOKE, true, path)
	return true
