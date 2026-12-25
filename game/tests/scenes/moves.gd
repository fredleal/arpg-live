extends Node3D
## The four movements of the hero, on the left, and of one enemy, on the right, stopped while all
## are under way: from the top, walking, attacking, being hit and dying.

const HERO: PackedScene = preload("res://features/hero/hero.tscn")
const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
## Tick at which the scene stops.
const STOP_TICK := 16
## Ticks a dying body has been falling when it stops.
const FALL_TICKS := 12
## Meters across and down the screen. The hero column is on the left.
const COLUMN := 2.5
const ROWS: Array[float] = [-4.5, -1.5, 1.5, 4.5]
## Left of each row, the hero first.
const NAMES: Array[String] = ["Walk", "Attack / hit", "Hit / attack", "Die"]
## Meters between an attacker and the one it hits.
const APART := 1.3

var _attacks: Array[SimCommand] = []

@onready var _world: World = $World
@onready var _room: Room = $Room
@onready var _effects: CombatEffects = $CombatEffects


func _ready() -> void:
	push_error("Broken on purpose, to see godot-build turn red")
	# The dying are killed by a developer command.
	_world.allows_developer = true
	_world.start(_room.bounds)
	_effects.follow(_world)
	_add_walkers()
	_add_fight(HERO_STATS, ENEMY_STATS, ROWS[1])
	_add_fight(ENEMY_STATS, HERO_STATS, ROWS[2])
	var dying: Array[int] = [_add(HERO_STATS, -COLUMN, ROWS[3]), _add(ENEMY_STATS, COLUMN, ROWS[3])]
	_run(dying)
	_world.paused = true
	_name_the_rows()


## A place on the floor, from where it is on the screen: across to the right, and down.
func _place(across: float, down: float) -> Vector2:
	return (Vector2(1, -1) * across + Vector2(1, 1) * down) / sqrt(2)


func _add(stats: ActorStats, across: float, down: float) -> int:
	var id := _world.simulation.add_actor(stats, _place(across, down))
	if stats == HERO_STATS:
		var hero: Hero = HERO.instantiate()
		add_child(hero)
		hero.follow(_world, id)
	else:
		Enemy.add_to(self, _world, id)
	return id


func _add_walkers() -> void:
	for each: Array in [[HERO_STATS, -COLUMN], [ENEMY_STATS, COLUMN]]:
		var id := _add(each[0], each[1] - 1.0, ROWS[0])
		_world.send(SimCommand.move(id, _place(each[1] + 2.0, ROWS[0])))


## The attacker is on the side of its own kind, so each column shows its own movement.
func _add_fight(attacker: ActorStats, target: ActorStats, down: float) -> void:
	var side := -1.0 if attacker == HERO_STATS else 1.0
	var from := _add(attacker, side * APART / 2, down)
	var to := _add(target, -side * APART / 2, down)
	_attacks.append(SimCommand.attack(from, to))


## Kills and attacks at the ticks that leave each movement where it reads best.
func _run(dying: Array[int]) -> void:
	for tick in range(1, STOP_TICK + 1):
		if tick == STOP_TICK - FALL_TICKS:
			for id in dying:
				_world.send(SimCommand.kill(id))
		if tick == STOP_TICK:
			for attack in _attacks:
				_world.send(attack)
		_world.step()


func _name_the_rows() -> void:
	for row in ROWS.size():
		var label := Label3D.new()
		label.text = NAMES[row]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.pixel_size = 0.01
		label.font_size = 56
		label.outline_size = 16
		var at := _place(-COLUMN - 3.0, ROWS[row])
		label.position = Vector3(at.x, 0.8, at.y)
		add_child(label)
