class_name SkillLocks
extends RefCounted
## Which skills the first run of a player begins with (ADR 0061). The floors below open the others,
## and every run after it has them all.

const OPTION := "played_a_run"


## Call it before the first tick of a run. Without a path, as in test scenes, all stay open.
static func lock_first_run(path: String, hero: SimActor) -> void:
	if path.is_empty() or hero.stats.skills.is_empty():
		return
	if is_first_run(path):
		hero.open_skills = hero.stats.skills_at_first


## Whether no run has ended yet, so that skills begin locked. Without a path none do.
static func is_first_run(path: String) -> bool:
	return not path.is_empty() and PlayerSave.load_file(path).options.get(OPTION) != true


## A run was won or lost.
static func end_run(path: String) -> void:
	if not path.is_empty():
		PlayerSave.keep_option(OPTION, true, path)
