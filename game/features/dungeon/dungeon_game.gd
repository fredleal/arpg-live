extends Node3D
## The published game: the hero fights through the dungeon of a seed to its exit. On the web,
## `?seed=<number>` chooses the dungeon.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")

var _hero_id: int
## The run that is drawn. Opening a situation replaces the one of the world.
var _shown: Simulation

@onready var _world: World = $World
@onready var _view: FloorView = $FloorView
@onready var _looks: DungeonLookView = $Looks
@onready var _hero: Hero = $Hero
@onready var _marker: DestinationMarker = $DestinationMarker
@onready var _bodies: DungeonBodies = $Bodies
@onready var _exit: ExitMarker = $ExitMarker
@onready var _minimap: Minimap = $Minimap
@onready var _orders: HeroOrders = $HeroOrders
@onready var _pointer: PointerMove = $PointerMove
@onready var _effects: CombatEffects = $CombatEffects
@onready var _action: ActionMove = $ActionMove
@onready var _seed_label: Label = $Hud/Seed
@onready var _hud: FightHud = $Hud
@onready var _sounds: FightSounds = $FightSounds
@onready var _loot: LootView = $LootView


func _ready() -> void:
	var query := BrowserAddress.new().query() if OS.has_feature("web") else ""
	_world.opens_any_run = true
	_world.ticked.connect(_stop_when_won)
	_orders.world = _world
	_effects.follow(_world)
	_hud.restart_requested.connect(_on_restart_requested)
	start(DungeonRun.seed_in(query))


func _process(_delta: float) -> void:
	if _world.simulation != _shown:
		_show_run()
	_show_state()


## Begins the dungeon of `seed_value`.
func start(seed_value: int) -> void:
	var dungeon := DungeonGenerator.generate(RULES, seed_value)
	_hero_id = DungeonRun.start(_world, dungeon, RULES, seed_value)
	_orders.actor_id = _hero_id
	_world.paused = false
	_hero.basis = Basis.IDENTITY
	_show_run()
	_show_state()


func _on_restart_requested() -> void:
	var result := Outcome.of(_world.simulation, _hero_id)
	start(DungeonRun.seed_after(_world.simulation.seed_value, result))


## The hero stays at the exit: an enemy must not kill the winner.
func _stop_when_won(_events: Array[SimEvent]) -> void:
	if Outcome.of(_world.simulation, _hero_id) == Outcome.Result.WON:
		_world.paused = true


func _show_state() -> void:
	_seed_label.text = tr("SEED") % _world.simulation.seed_value
	_hud.show_health(_world.simulation.actor(_hero_id).health)
	_hud.show_result(Outcome.of(_world.simulation, _hero_id))


func _show_run() -> void:
	_shown = _world.simulation
	# A press that was still held when the last run ended must not move the new hero.
	_pointer.release()
	_action.release()
	_hero.follow(_world, _hero_id)
	_marker.follow(_world, _hero_id)
	_view.follow(_world, _hero_id)
	_looks.show_look(_shown)
	_bodies.show_run(_world, _hero_id)
	_show_exit()
	_minimap.follow(_world, _hero_id)
	_sounds.follow(_world, _hero_id)
	_loot.follow(_world, _hero_id)


## A run without an exit, such as one of another scene, gets no marker.
func _show_exit() -> void:
	_exit.hide()
	_minimap.exit = Vector2.INF
	if _shown.exit_radius > 0:
		_exit.show_at(_shown.exit_point)
		_minimap.exit = _shown.exit_point
