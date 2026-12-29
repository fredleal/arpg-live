class_name MarksRoom
extends RefCounted
## Sets up one run of the marks test room (`?scene=marks`, issue #419): a closed room, the warrior
## with the chain and the spin, and the waves. The scene and the robots share it.

const HERO: ActorStats = preload("res://features/marks/marks_hero.tres")
const RULES: MarkBurst = preload("res://features/marks/marks_rules.tres")
const WAVES: WavePlan = preload("res://features/marks/marks_waves.tres")
## Tiles, the walls around it included.
const SIZE := Vector2i(16, 14)
## How many may strike the hero at once.
const CLOSE_ATTACKERS := 3
## Half a beat of the music, which plays 120 beats a minute.
const BEAT_TICKS := 15


static func bounds() -> Rect2:
	return Rect2(Vector2.ZERO, SIZE)


## `simulation` is new, with `bounds`. The hero is its first actor.
static func set_up(simulation: Simulation) -> void:
	simulation.floor_map = FloorMap.new(Vector2i.ZERO, _rows())
	simulation.marks.table = RULES
	simulation.beat_ticks = BEAT_TICKS
	simulation.close_attackers = CLOSE_ATTACKERS
	simulation.add_actor(HERO, Vector2(SIZE) / 2)
	simulation.waves.add(Rect2i(Vector2i.ONE, SIZE - Vector2i.ONE * 2), WAVES)
	simulation.waves.wins = true


static func _rows() -> PackedStringArray:
	var wall := FloorMap.WALL.repeat(SIZE.x)
	var inner := FloorMap.WALL + FloorMap.FLOOR.repeat(SIZE.x - 2) + FloorMap.WALL
	var rows := PackedStringArray([wall])
	for y in SIZE.y - 2:
		rows.append(inner)
	rows.append(wall)
	return rows
