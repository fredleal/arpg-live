extends "res://tests/scenes/hero.gd"
## Fifty enemies in rings around the hero, each hit by the next one in the same tick, and a strong
## hit on the hero. It opens paused right after: tap to go on, and it repeats every second. The
## button turns the shake of the camera off.

const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const HERO_ID := 1
## How many stand in each ring, and its size in meters.
const RINGS: Dictionary[int, float] = {8: 2.4, 17: 5.0, 25: 7.4}
const STRONG_DAMAGE := 35
## Ticks between the hits and the pause.
const LATER := 4

@onready var _effects: CombatEffects = $CombatEffects


func _ready() -> void:
	# The hero is healed again and again.
	_world.allows_developer = true
	super()
	_effects.follow(_world)
	var ids: Array[int] = []
	for count in RINGS:
		for index in count:
			var way := Vector2.from_angle(TAU * index / count)
			ids.append(_add(way * RINGS[count], ids.size()))
	for index in ids.size():
		_world.send(SimCommand.attack(ids[index], ids[index - 1]))
	# One more on the hero, by someone who is not drawn.
	_world.send(SimCommand.attack(_world.simulation.add_actor(_puncher(), Vector2(7, 7)), HERO_ID))
	_world.ticked.connect(_keep_alive)
	for tick in LATER + 1:
		_world.step()
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false


func _add(at: Vector2, index: int) -> int:
	var stats: ActorStats = ENEMY_STATS.duplicate(true)
	stats.max_health = 1000
	stats.attack.damage = 3 + index % 9
	# All hit in the same tick.
	stats.attack.prepare_ticks = 0
	stats.attack.reach = 30.0
	var id := _world.simulation.add_actor(stats, at)
	Enemy.add_to(self, _world, id)
	return id


func _puncher() -> ActorStats:
	var stats: ActorStats = ENEMY_STATS.duplicate(true)
	stats.attack.damage = STRONG_DAMAGE
	stats.attack.prepare_ticks = 0
	stats.attack.reach = 30.0
	return stats


func _keep_alive(events: Array[SimEvent]) -> void:
	if not events.is_empty():
		_world.send(SimCommand.heal(HERO_ID))
