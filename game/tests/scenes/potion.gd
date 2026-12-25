extends Node3D
## A hurt hero with two potions and one more on the floor. It starts paused: press the button or a
## drink key, then any other press lets the run go on.

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const POTION: Item = preload("res://features/potion/healing_potion.tres")
const DAMAGE := 70
const CARRIED := 2
const ON_FLOOR := Vector2(2, -2)

@onready var _world: World = $World
@onready var _room: Room = $Room
@onready var _hero: Hero = $Hero
@onready var _orders: HeroOrders = $HeroOrders
@onready var _loot: LootView = $LootView
@onready var _hud: FightHud = $Hud


func _ready() -> void:
	_world.start(_room.bounds)
	var simulation := _world.simulation
	var hero_id := simulation.add_actor(HERO_STATS, Vector2.ZERO)
	var hero := simulation.actor(hero_id)
	hero.health.apply_damage(DAMAGE)
	for count in CARRIED:
		Potions.take(hero, POTION)
	Loot.lay(simulation, POTION, ON_FLOOR)
	_orders.world = _world
	_orders.actor_id = hero_id
	_world.paused = true
	_hero.follow(_world, hero_id)
	_loot.follow(_world, hero_id)


func _process(_delta: float) -> void:
	_hud.show_health(_orders.hero().health)


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false
