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
## The skill of `Hint.OPENED`.
@export var skill := ""
## Where the exit is, or zero for none.
@export var exit_at := Vector2.ZERO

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
		if hint == HintRules.Hint.SKILL:
			_add_enemy(hero_id, Vector2(1.5, 0))
			_add_enemy(hero_id, Vector2(-1.5, 1.5))
	if exit_at != Vector2.ZERO:
		_world.simulation.exit_point = exit_at
		_world.simulation.exit_radius = 1.0
		($ExitMarker as ExitMarker).show_run(_world.simulation)
	_orders.world = _world
	_orders.actor_id = hero_id
	_world.paused = true
	_hero.follow(_world, hero_id)
	# A test brings a path of its own before the scene starts to draw.
	if _hints.path.is_empty():
		_hints.path = "user://hint_test.json"
		_learn_the_others(hero)
	if hint == HintRules.Hint.DASH:
		_wait_for_a_warning(hero)


func _process(_delta: float) -> void:
	_hud.show_health(_orders.hero().health)


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false


func _learn_the_others(hero: SimActor) -> void:
	var ids: Array[String] = []
	for each: HintRules.Hint in HintRules.Hint.values():
		ids.append(HintRules.id(each))
	for each: CommandAbility in hero.stats.skills:
		ids.append(HintRules.id(HintRules.Hint.OPENED, each.command_name()))
	var wanted := HintRules.id(hint, skill)
	for id: String in ids:
		HintMemory.keep(id, 0 if id == wanted else HintMemory.LEARNED, _hints.path)


## The hint about rolling needs an attack on its way.
func _wait_for_a_warning(hero: SimActor) -> void:
	for tick in 300:
		if WarningRules.is_warned(_world.simulation, hero, hero.position):
			return
		_world.step()


func _add_enemy(hero_id: int, at := enemy_at) -> void:
	var enemy_id := _world.simulation.add_actor(ENEMY_STATS, at)
	_world.simulation.hunt(enemy_id, hero_id)
	Enemy.add_to(self, _world, enemy_id)
