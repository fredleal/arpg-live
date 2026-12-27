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
## Whether it is drawn with a blade before it wears any weapon.
@export var holds_blade: bool


func id() -> String:
	return resource_path.get_file().get_basename()


## The numbers of its hero at the start: a copy of `stats` with the attacks of `weapon`.
func armed_stats() -> ActorStats:
	var armed: ActorStats = stats.duplicate()
	weapon.arm(armed)
	return armed
