extends Node3D
## A small floor with walls that the hero walks on. The hero starts behind a wall, with an enemy
## next to it, and the label counts the draw calls of the whole frame.

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const ROWS: Array[String] = [
	"################",
	"#..............#",
	"#..............#",
	"#.......##.....#",
	"#.......##.....#",
	"#...######.....#",
	"#..............#",
	"#..#...........#",
	"#..#.....#.....#",
	"#..#.....#.....#",
	"#........#.....#",
	"################",
]
## In front of both, seen from the camera, runs the wall of row 5.
const HERO_START := Vector2(6.5, 4.5)
const ENEMY_START := Vector2(4.5, 4.5)

@onready var _world: World = $World
@onready var _view: FloorView = $FloorView
@onready var _hero: Hero = $Hero
@onready var _enemy: Enemy = $Enemy
@onready var _marker: DestinationMarker = $DestinationMarker
@onready var _orders: HeroOrders = $HeroOrders
@onready var _calls: Label = $Hud/DrawCalls


func _ready() -> void:
	_world.start(Rect2(0, 0, ROWS[0].length(), ROWS.size()))
	_world.simulation.floor_map = FloorMap.new(Vector2i.ZERO, PackedStringArray(ROWS))
	var hero_id := _world.simulation.add_actor(HERO_STATS, HERO_START)
	_enemy.actor_id = _world.simulation.add_actor(ENEMY_STATS, ENEMY_START)
	_orders.world = _world
	_orders.actor_id = hero_id
	_hero.follow(_world, hero_id)
	_marker.follow(_world, hero_id)
	_view.follow(_world, hero_id)
	_enemy.refresh()
	($CombatEffects as CombatEffects).follow(_world)
	($CombatEffects as CombatEffects).track(_enemy.actor_id, _enemy)


func _process(_delta: float) -> void:
	var calls := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
	)
	_calls.text = "Draw calls: %d" % calls
