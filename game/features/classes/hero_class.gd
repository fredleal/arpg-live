class_name HeroClass
extends Resource
## One class of hero, so that a new class is a `.tres` file. Its file name is the name that
## recordings and `?class=` use.

## Its name in each language of the game, by the language code.
@export var names: Dictionary[String, String]
## What it starts with, before its weapon.
@export var stats: ActorStats
@export var weapon: Weapon
## The commands of its skills, in the order of the bar.
@export var skills: Array[String]
## One sentence about it in each language of the game, by the language code.
@export var about: Dictionary[String, String]
## From 1, the easiest, to 3.
@export_range(1, 3) var difficulty := 1
## Its shape, its weapon and its colors.
@export var look: HeroLook
## A class that is not ready is false here, so that the choice does not show it.
@export var playable := true
## The seed of the first dungeon of this class: a kind one (`DungeonProgress`).
@export var first_seed := 1


func id() -> String:
	return resource_path.get_file().get_basename()


func shown_name() -> String:
	return names.get(Language.shown(), id())


## The numbers of its hero at the start: a copy of `stats` with the attacks of `weapon`.
func armed_stats() -> ActorStats:
	var armed: ActorStats = stats.duplicate()
	weapon.arm(armed)
	return armed
