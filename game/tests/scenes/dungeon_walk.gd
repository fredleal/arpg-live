extends Node3D
## The hero walks through the dungeon of a seed and fights in it. On the web, `?seed=<number>`
## chooses the dungeon.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")

var _hero_id: int
## The run that is drawn. Opening a situation replaces the one of the world.
var _shown: Simulation

@onready var _world: World = $World
@onready var _view: FloorView = $FloorView
@onready var _hero: Hero = $Hero
@onready var _marker: DestinationMarker = $DestinationMarker
@onready var _bodies: DungeonBodies = $Bodies
@onready var _exit: ExitMarker = $ExitMarker
@onready var _minimap: Minimap = $Minimap
@onready var _orders: HeroOrders = $HeroOrders
@onready var _pointer: PointerMove = $PointerMove
@onready var _effects: CombatEffects = $CombatEffects
@onready var _status: Label = $Hud/Status


func _ready() -> void:
	var query := BrowserAddress.new().query() if OS.has_feature("web") else ""
	var seed_value := DungeonRun.seed_in(query)
	var dungeon := DungeonGenerator.generate(RULES, seed_value)
	_world.opens_any_run = true
	_hero_id = DungeonRun.start(_world, dungeon, RULES.enemy, seed_value)
	_orders.world = _world
	_orders.actor_id = _hero_id
	_effects.follow(_world)
	_effects.track(_hero_id, _hero)
	_show_run()


func _process(_delta: float) -> void:
	if _world.simulation != _shown:
		_show_run()
	var health := _world.simulation.actor(_hero_id).health
	var values := [_shown.seed_value, health.current, health.maximum]
	_status.text = "Seed %d   Hero %d / %d" % values


func _show_run() -> void:
	_shown = _world.simulation
	_pointer.release()
	_hero.follow(_world, _hero_id)
	_hero.visible = not _shown.actor(_hero_id).health.is_dead()
	_marker.follow(_world, _hero_id)
	_view.follow(_world, _hero_id)
	_bodies.show_run(_world, _hero_id)
	_show_exit()
	_minimap.follow(_world, _hero_id)


## The exit is not part of a run yet, so it comes from the seed. A run on another floor, such as
## one of older rules or of another scene, gets none.
func _show_exit() -> void:
	var dungeon := DungeonGenerator.generate(RULES, _shown.seed_value)
	_exit.hide()
	_minimap.exit = Vector2.INF
	if _shown.floor_map != null and _shown.floor_map.rows == dungeon.rows:
		_exit.show_at(dungeon.exit)
		_minimap.exit = dungeon.exit
