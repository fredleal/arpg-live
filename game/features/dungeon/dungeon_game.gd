extends Node3D
## The published game: the hero fights through the dungeon of a seed to its exit. On the web,
## `?seed=<number>` chooses the dungeon.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")

## Where the progress is kept. Only the published game keeps it, not the test scenes made of it.
var save_path := PlayerSave.PATH

var _hero_id: int
var _progress: DungeonProgress
## The run that `start` began, until it is won: no other run counts, such as an opened situation.
var _own: Simulation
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
@onready var _chests: ChestView = $ChestView
@onready var _light: DungeonLight = $DungeonLight
@onready var _torches: TorchView = $Torches


func _ready() -> void:
	var query := BrowserAddress.new().query() if OS.has_feature("web") else ""
	_world.opens_any_run = true
	_world.ticked.connect(_stop_when_won)
	_orders.world = _world
	_effects.follow(_world)
	_hud.restart_requested.connect(_on_restart_requested)
	var published: bool = (
		scene_file_path == ProjectSettings.get_setting("application/run/main_scene")
	)
	_light.hero = _hero
	_light.set_shadows(LightSetting.has_shadows(query))
	_torches.hero = _hero
	_progress = DungeonProgress.open(query, save_path if published else "")
	start(_progress.seed_value)


func _process(_delta: float) -> void:
	if _world.simulation != _shown:
		_show_run()
	_show_state()


## Begins the dungeon of `seed_value`, with what the hero has kept.
func start(seed_value: int) -> void:
	var dungeon := DungeonGenerator.generate(RULES, seed_value)
	_progress.seed_value = seed_value
	_hero_id = DungeonRun.start(_world, dungeon, RULES, seed_value)
	_own = _world.simulation
	_progress.dress(_own.actor(_hero_id))
	_orders.actor_id = _hero_id
	_world.paused = false
	_hero.basis = Basis.IDENTITY
	_show_run()
	_show_state()


## After a win the progress is at the next dungeon, after a loss still at the same one.
func _on_restart_requested() -> void:
	start(_progress.seed_value)


## The hero stays at the exit: an enemy must not kill the winner.
func _stop_when_won(_events: Array[SimEvent]) -> void:
	if Outcome.of(_world.simulation, _hero_id) == Outcome.Result.WON:
		_world.paused = true
		if _world.simulation == _own:
			_own = null
			_progress.win(_world.simulation.actor(_hero_id))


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
	_chests.follow(_world, _hero_id)
	_show_light()


## The bodies glow, so that they stand out also far from a torch. A run of another scene has no
## rooms here, and so it may get few torches or none.
func _show_light() -> void:
	var rooms := DungeonGenerator.generate(RULES, _shown.seed_value).rooms
	var torches: Array[Vector3] = []
	if _view.map():
		torches = TorchPlan.of(_view.map(), rooms, _shown.seed_value)
	_torches.show_torches(torches)
	for bodies: Node in [_hero, _bodies, _chests]:
		Glow.on(bodies)


## A run without an exit, such as one of another scene, gets no marker.
func _show_exit() -> void:
	_exit.hide()
	_minimap.exit = Vector2.INF
	if _shown.exit_radius > 0:
		_exit.show_at(_shown.exit_point)
		_minimap.exit = _shown.exit_point
