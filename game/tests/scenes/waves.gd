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

## The run whose enemies have bodies.
var _shown: Simulation

@onready var _world: World = $World
@onready var _view: FloorView = $FloorView
@onready var _hero: Hero = $Hero
@onready var _marker: DestinationMarker = $DestinationMarker
@onready var _orders: HeroOrders = $HeroOrders


func _ready() -> void:
	_world.start(Rect2(0, 0, ROWS[0].length(), ROWS.size()), 1)
	_world.simulation.floor_map = FloorMap.new(Vector2i.ZERO, PackedStringArray(ROWS))
	var hero_id := _world.simulation.add_actor(_hero_stats(), HERO_START)
	_world.simulation.waves.add(ROOM, _plan())
	_orders.world = _world
	_orders.actor_id = hero_id
	_hero.follow(_world, hero_id)
	_marker.follow(_world, hero_id)
	_view.follow(_world, hero_id)
	_show_bodies()
	($WaveView as WaveView).follow(_world)
	($CombatEffects as CombatEffects).follow(_world)


## Opening a situation replaces the run.
func _process(_delta: float) -> void:
	if _world.simulation != _shown:
		_show_bodies()


func _show_bodies() -> void:
	_shown = _world.simulation
	($Bodies as DungeonBodies).show_run(_world, _orders.actor_id)


## This scene has no health bar, potion or restart, so the hero lasts longer than in the game.
func _hero_stats() -> ActorStats:
	var stats: ActorStats = HERO_STATS.duplicate()
	stats.max_health = 400
	return stats


func _plan() -> WavePlan:
	var plan := WavePlan.new()
	for count in [3, 5]:
		var wave := Wave.new()
		for index in count:
			wave.enemies.append(ENEMY_STATS)
		plan.waves.append(wave)
	return plan
