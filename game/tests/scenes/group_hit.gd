extends "res://tests/scenes/hero.gd"
## The hero swings at one enemy, then at three, then at eight, again and again: a hit on a group
## freezes the picture, shakes it and sounds deeper, and the eight more than the three. The button
## turns the shake and the freeze off.

const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const HERO_ID := 1
## How many stand in each group. The groups are evenly around the hero.
const GROUPS: Array[int] = [1, 3, 8]
## Meters from the hero to a group, and between two of one group.
const AWAY := 4.0
const APART := 0.8
## Degrees and meters that a swing takes in: a whole group, and none of the next one.
const ARC := 90
const REACH := 6.0
## Ticks from one swing to the next.
const EVERY := 80

var _first_of: Array[int] = []
var _next := 0

@onready var _effects: CombatEffects = $CombatEffects


func _ready() -> void:
	super()
	_arm()
	_effects.follow(_world)
	($FightSounds as FightSounds).follow(_world, HERO_ID)
	for index in GROUPS.size():
		_add_group(GROUPS[index], TAU * index / GROUPS.size())
	_world.ticked.connect(_swing_in_turn)


func _arm() -> void:
	var hero := _world.simulation.actor(HERO_ID)
	var stats: ActorStats = hero.stats.duplicate(true)
	stats.attack.arc_degrees = ARC
	stats.attack.reach = REACH
	stats.attack.cooldown_ticks = EVERY
	stats.attack.damage = 5
	hero.stats = stats
	hero.attack = stats.attack


## In rows of three, the first one in the middle of the nearest row.
func _add_group(count: int, angle: float) -> void:
	var way := Vector2.from_angle(angle)
	for index in count:
		var row := index / 3
		var across := (index + 1) % 3 - 1
		var at := way * (AWAY + APART * row) + way.orthogonal() * APART * across
		var id := _add(_room.bounds.get_center() + at)
		if index == 0:
			_first_of.append(id)


## They neither walk nor hit back.
func _add(at: Vector2) -> int:
	var stats: ActorStats = ENEMY_STATS.duplicate(true)
	stats.max_health = 1000
	stats.detection = 0.0
	stats.attack.damage = 0
	stats.speed = 0.0
	var id := _world.simulation.add_actor(stats, at)
	Enemy.add_to(self, _world, id)
	return id


func _swing_in_turn(_events: Array[SimEvent]) -> void:
	if _world.simulation.tick_count % EVERY != 1:
		return
	_world.send(SimCommand.attack(HERO_ID, _first_of[_next]))
	_next = (_next + 1) % _first_of.size()
