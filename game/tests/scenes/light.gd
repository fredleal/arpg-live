extends Node3D
## A small dungeon floor in the dark: a light on the hero, one at the start and one at the exit. It
## opens paused while a brute prepares, with more enemies, most of them far from every light. The
## button turns the lights off and on at the same moment. `light_off.tscn` opens without them.

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const BRUTE_STATS: ActorStats = preload("res://features/brute/brute.tres")
const DARK: PackedScene = preload("res://features/light/dungeon_light.tscn")
const DAY: PackedScene = preload("res://features/room/daylight.tscn")
const ROWS: Array[String] = [
	"####################",
	"#..................#",
	"#..................#",
	"#......##..........#",
	"#......##..........#",
	"#............##....#",
	"#............##....#",
	"#.....##...........#",
	"#..................#",
	"#..................#",
	"#..................#",
	"####################",
]
const START := Vector2(2.5, 9.5)
const EXIT := Vector2(17.5, 2.5)
const HERO_AT := Vector2(10.0, 6.0)
const BRUTE_AT := Vector2(11.4, 4.8)
## Two where nothing lights them, and one in the light of the start.
const ENEMIES: Array[Vector2] = [Vector2(3.5, 2.5), Vector2(5.5, 1.5), Vector2(3.5, 8.5)]
const FAR_BRUTE := Vector2(16.5, 9.5)
## Ticks the scene runs before it pauses: most of the preparation of the brute.
const OPENING_TICKS := 32

## Whether it opens with the light of the dungeon.
@export var lit := true

var _hero_id: int
var _light: Node3D

@onready var _world: World = $World
@onready var _view: FloorView = $FloorView
@onready var _hero: Hero = $Hero
@onready var _orders: HeroOrders = $HeroOrders
@onready var _effects: CombatEffects = $CombatEffects
@onready var _button: Button = $Hud/Lights


func _ready() -> void:
	_set_up_run()
	($ExitMarker as ExitMarker).show_at(EXIT)
	_set_lights(lit)
	_button.pressed.connect(func() -> void: _set_lights(not _light is DungeonLight))
	for tick in OPENING_TICKS:
		_world.step()
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		_world.paused = false


func _set_up_run() -> void:
	_world.start(Rect2(0, 0, ROWS[0].length(), ROWS.size()))
	_world.simulation.floor_map = FloorMap.new(Vector2i.ZERO, PackedStringArray(ROWS))
	_hero_id = _world.simulation.add_actor(HERO_STATS, HERO_AT)
	_orders.world = _world
	_orders.actor_id = _hero_id
	_hero.follow(_world, _hero_id)
	Glow.on(_hero)
	_view.follow(_world, _hero_id)
	($DestinationMarker as DestinationMarker).follow(_world, _hero_id)
	_effects.follow(_world)
	_effects.track(_hero_id, _hero)
	_add_enemies()


func _add_enemies() -> void:
	var brute := _add_enemy(BRUTE_STATS, BRUTE_AT)
	_world.simulation.hunt(brute, _hero_id)
	for at: Vector2 in ENEMIES:
		_add_enemy(ENEMY_STATS, at)
	_add_enemy(BRUTE_STATS, FAR_BRUTE)


func _add_enemy(stats: ActorStats, at: Vector2) -> int:
	var id := _world.simulation.add_actor(stats, at)
	var body := Enemy.add_to(self, _world, id)
	Glow.on(body)
	_effects.track(id, body)
	return id


## Swaps the light of the dungeon and plain daylight.
func _set_lights(on: bool) -> void:
	if _light:
		remove_child(_light)
		_light.queue_free()
	_light = DARK.instantiate() if on else DAY.instantiate()
	# The names that the unit tests look for.
	_light.name = "DungeonLight" if on else "Daylight"
	add_child(_light)
	var dungeon := _light as DungeonLight
	if dungeon:
		dungeon.hero = _hero
		dungeon.show_places([START, EXIT])
	_button.text = "Lights: on" if on else "Lights: off"
