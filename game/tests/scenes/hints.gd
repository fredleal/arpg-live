extends Node3D
## One hint of the first run, with its own save file. It starts paused: any press but the one that
## does what the hint says lets the run go on, so that the hint can go away.

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const POTION: Item = preload("res://features/potion/healing_potion.tres")

@export var hint := HintRules.Hint.WALK
## Where the enemy stands, or zero for none.
@export var enemy_at := Vector2.ZERO
@export var damage := 0

@onready var _world: World = $World
@onready var _room: Room = $Room
@onready var _hero: Hero = $Hero
@onready var _orders: HeroOrders = $HeroOrders
@onready var _hud: FightHud = $Hud
@onready var _hints: Hints = $Hints


func _ready() -> void:
	_world.start(_room.bounds)
	var hero_id := _world.simulation.add_actor(HERO_STATS, Vector2.ZERO)
	var hero := _world.simulation.actor(hero_id)
	hero.health.apply_damage(damage)
	Potions.take(hero, POTION)
	if enemy_at != Vector2.ZERO:
		_add_enemy(hero_id)
	_orders.world = _world
	_orders.actor_id = hero_id
	_world.paused = true
	_hero.follow(_world, hero_id)
	# A test brings a path of its own before the scene starts to draw.
	if _hints.path.is_empty():
		_hints.path = "user://hint_test.json"
		HintMemory.keep(HintRules.ALL & ~HintRules.bit(hint), _hints.path)


func _process(_delta: float) -> void:
	_hud.show_health(_orders.hero().health)


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false


func _add_enemy(hero_id: int) -> void:
	var enemy_id := _world.simulation.add_actor(ENEMY_STATS, enemy_at)
	_world.simulation.hunt(enemy_id, hero_id)
	Enemy.add_to(self, _world, enemy_id)
