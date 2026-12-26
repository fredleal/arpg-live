extends Node3D
## A room with two doors that shuts and releases two waves. The hero starts well inside, so it shuts
## at once: the first screenshot shows the walled doors and the warnings.

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const ROWS: Array[String] = [
	"################",
	"###..........###",
	"###..........###",
	"###..........###",
	"................",
	"................",
	"###..........###",
	"###..........###",
	"###..........###",
	"################",
]
const ROOM := Rect2i(3, 1, 10, 8)
const HERO_START := Vector2(8, 5)

@onready var _world: World = $World
@onready var _view: FloorView = $FloorView
@onready var _hero: Hero = $Hero
@onready var _marker: DestinationMarker = $DestinationMarker
@onready var _orders: HeroOrders = $HeroOrders


func _ready() -> void:
	_world.start(Rect2(0, 0, ROWS[0].length(), ROWS.size()), 1)
	_world.simulation.floor_map = FloorMap.new(Vector2i.ZERO, PackedStringArray(ROWS))
	var hero_id := _world.simulation.add_actor(HERO_STATS, HERO_START)
	_world.simulation.waves.add(ROOM, _plan())
	_orders.world = _world
	_orders.actor_id = hero_id
	_hero.follow(_world, hero_id)
	_marker.follow(_world, hero_id)
	_view.follow(_world, hero_id)
	($Bodies as DungeonBodies).show_run(_world, hero_id)
	($WaveView as WaveView).follow(_world)
	($CombatEffects as CombatEffects).follow(_world)


func _plan() -> WavePlan:
	var plan := WavePlan.new()
	for count in [3, 5]:
		var wave := Wave.new()
		for index in count:
			wave.enemies.append(ENEMY_STATS)
		plan.waves.append(wave)
	return plan
