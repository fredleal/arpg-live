extends Node3D
## The hero and the five kinds of enemy side by side in each of their moves, stopped while all are
## under way: from the top, standing, walking, attacking (the brute and the boss prepare), being hit
## and dying.

const HERO: PackedScene = preload("res://features/hero/hero.tscn")
const SWORD: Item = preload("res://features/loot/rusty_sword.tres")
## Left to right. The hero is the first.
const KINDS: Array[ActorStats] = [
	preload("res://features/hero/hero.tres"),
	preload("res://features/enemy/enemy.tres"),
	preload("res://features/archer/archer.tres"),
	preload("res://features/brute/brute.tres"),
	preload("res://features/boss/boss.tres"),
	preload("res://features/healer/healer.tres"),
]
const NAMES: Array[String] = ["Stand", "Walk", "Attack", "Hit", "Die"]
## Tick at which the scene stops.
const STOP_TICK := 60
## Ticks from the start of each move until then.
const WALK_TICKS := 20
const STRUCK_TICKS := 3
const HIT_TICKS := 2
const FALL_TICKS := 18
## Meters on the floor from one place to the next, across and down the screen.
const COLUMN := 3.7
const ROW := 7.8
## Meters to the other one in a fight, which is not drawn.
const APART := 1.3

## Shows no colors, to compare the shapes alone.
@export var gray := false

## What to send at each tick.
var _orders: Dictionary[int, Array] = {}

@onready var _world: World = $World


func _ready() -> void:
	# The dying are killed by a developer command.
	_world.allows_developer = true
	_world.start(Rect2(-40, -40, 80, 80))
	for column in KINDS.size():
		_add_column(KINDS[column], (column - (KINDS.size() - 1) / 2.0) * COLUMN)
	for tick in range(1, STOP_TICK + 1):
		for order: SimCommand in _orders.get(tick, []):
			_world.send(order)
		_world.step()
	_world.paused = true
	_name_the_rows()
	if gray:
		_take_the_colors()


func _add_column(stats: ActorStats, across: float) -> void:
	_add(stats, _place(across, 0))
	var way := _place(1, 0) - _place(0, 0)
	var walked := way * stats.speed * WALK_TICKS / Simulation.TICKS_PER_SECOND
	var walker := _add(stats, _place(across, 1) - walked)
	_at(WALK_TICKS, SimCommand.move(walker, _place(across, 1) + way))
	var attacker := _add(stats, _place(across, 2))
	var prepares := stats.attack.prepare_ticks * 3 / 4
	_at(maxi(prepares, STRUCK_TICKS), SimCommand.attack(attacker, _add_foe(_place(across, 2))))
	var hurt := _add(stats, _place(across, 3))
	_at(HIT_TICKS, SimCommand.attack(_add_foe(_place(across, 3)), hurt))
	_at(FALL_TICKS, SimCommand.kill(_add(stats, _place(across, 4))))


## Sends `order` so many ticks before the scene stops.
func _at(ticks_before: int, order: SimCommand) -> void:
	_orders.get_or_add(STOP_TICK - ticks_before, []).append(order)


## A place on the floor, from where it is on the screen: across to the right, and the row down.
func _place(across: float, row: int) -> Vector2:
	return (Vector2(1, -1) * across + Vector2.ONE * (row - 1.8) * ROW) / sqrt(2)


func _add(stats: ActorStats, at: Vector2) -> int:
	var id := _world.simulation.add_actor(stats, at)
	if stats == KINDS[0]:
		_world.simulation.actor(id).wear(SWORD)
		var hero: Hero = HERO.instantiate()
		add_child(hero)
		hero.follow(_world, id)
	else:
		Enemy.add_to(self, _world, id)
	return id


## Toward the camera and to the right, so that a fight is seen from the side.
func _add_foe(near: Vector2) -> int:
	return _world.simulation.add_actor(KINDS[0], near + Vector2(1, 0.1).normalized() * APART)


func _name_the_rows() -> void:
	for row in NAMES.size():
		var label := Label3D.new()
		label.text = NAMES[row]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.pixel_size = 0.01
		label.font_size = 56
		label.outline_size = 16
		var at := _place(-3.2 * COLUMN, row)
		label.position = Vector3(at.x, 0.8, at.y)
		add_child(label)


func _take_the_colors() -> void:
	var view: WorldEnvironment = $Daylight/Environment
	# Other scenes use the same resource.
	view.environment = view.environment.duplicate()
	view.environment.adjustment_enabled = true
	view.environment.adjustment_saturation = 0.0
