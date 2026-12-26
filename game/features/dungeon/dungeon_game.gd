extends Node3D
## The published game: the hero fights down the floors of a seed to the exit of the last one. On the
## web, `?seed=<number>` chooses the run.

## Where the progress is kept. Only the published game keeps it, not the test scenes made of it.
var save_path := PlayerSave.PATH
## Whether the published game begins on its title. Other tests of the game turn it off.
var shows_title := true

var _hero_id: int
var _progress: DungeonProgress
var _descent: DungeonDescent
## The run that `start` began, until it is won: no other run counts, such as an opened situation.
var _own: Simulation
## The run that is drawn. Opening a situation replaces the one of the world.
var _shown: Simulation
var _tally: RunTally
## Where best times are kept, also with `?seed=`, or "" when they are not.
var _times_path := ""
var _new_best := false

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
@onready var _floor_label: Label = $Hud/Floor
@onready var _hud: FightHud = $Hud
@onready var _sounds: FightSounds = $FightSounds
@onready var _loot: LootView = $LootView
@onready var _summary: RunSummary = $Hud/Summary
@onready var _menu: GameMenu = $Menu
@onready var _chests: ChestView = $ChestView
@onready var _light: DungeonLight = $DungeonLight
@onready var _torches: TorchView = $Torches


func _ready() -> void:
	var query := BrowserAddress.new().query() if OS.has_feature("web") else ""
	_world.opens_any_run = true
	_world.ticked.connect(_on_tick)
	_orders.world = _world
	_effects.follow(_world)
	_hud.shows_message = false
	_hud.restart_requested.connect(_on_restart_requested)
	var published: bool = (
		scene_file_path == ProjectSettings.get_setting("application/run/main_scene")
	)
	_set_up_light(query)
	_times_path = save_path if published else ""
	($Hints as Hints).path = _times_path
	_progress = DungeonProgress.open(query, _times_path)
	start(_progress.seed_value)
	# Test scenes made of the game keep `Esc` for the way back to their menu.
	if published:
		_set_up_menu(query)
	else:
		_menu.queue_free()


func _set_up_light(query: String) -> void:
	_light.hero = _hero
	_light.set_shadows(LightSetting.has_shadows(query))
	_torches.hero = _hero


func _process(_delta: float) -> void:
	if _world.simulation != _shown:
		_show_run()
	_show_state()


## Begins the run of `seed_value` with what the hero has kept, on its first floor. Test scenes can
## begin further down.
func start(seed_value: int, floor_number: int = 1) -> void:
	_progress.seed_value = seed_value
	_descent = DungeonDescent.new(seed_value)
	_descent.rules.floor_number = floor_number
	_show_floor(_descent.enter(_world, _progress.worn))


## Goes on down, if the floor that is played leads there.
func _descend() -> void:
	if _descent.leads_down(_world.simulation):
		_show_floor(_descent.go_down(_world))


func _show_floor(hero_id: int) -> void:
	_hero_id = hero_id
	_own = _descent.simulation
	_orders.actor_id = _hero_id
	_world.paused = false
	_hero.basis = Basis.IDENTITY
	_show_run()
	_show_state()


func _set_up_menu(query: String) -> void:
	_menu.options_path = save_path
	_menu.apply_options(query)
	_menu.new_dungeon_chosen.connect(_on_new_dungeon)
	_menu.seed_chosen.connect(_on_seed_chosen)
	# A press held since before the pause is over.
	_menu.closed.connect(_pointer.release)
	_menu.closed.connect(_action.release)
	if shows_title and not GameMenu.skips_title(query):
		_menu.show_screen(GameMenu.Screen.TITLE)


func _on_new_dungeon() -> void:
	_progress = DungeonProgress.open("", save_path)
	_progress.skip()
	start(_progress.seed_value)


## As `?seed=` does: the kept progress is neither read nor written.
func _on_seed_chosen(seed_value: int) -> void:
	_progress = DungeonProgress.open("?seed=%d" % seed_value, save_path)
	start(_progress.seed_value)


## After a win the progress is at the next dungeon, after a loss still at the same one.
func _on_restart_requested() -> void:
	start(_progress.seed_value)


## The hero stays at the exit: an enemy must not kill the winner.
func _on_tick(_events: Array[SimEvent]) -> void:
	_tally.add_tick(_world.simulation)
	if Outcome.of(_world.simulation, _hero_id) == Outcome.Result.WON:
		_world.paused = true
		if _descent.leads_down(_world.simulation):
			# Later: the run of the world must not change while it ticks.
			_descend.call_deferred()
		elif _world.simulation == _own:
			_own = null
			_progress.win(_world.simulation.actor(_hero_id))
			var seed_value := _world.simulation.seed_value
			_new_best = PlayerSave.keep_time(_times_path, seed_value, _tally.ticks)


func _show_state() -> void:
	_seed_label.text = tr("SEED") % _world.simulation.seed_value
	_floor_label.visible = _world.simulation == _descent.simulation
	_floor_label.text = tr("FLOOR") % [_descent.rules.floor_number, _descent.rules.count()]
	var guard := BossRules.fighting_guard(_world.simulation, _hero_id)
	var hero := _world.simulation.actor(_hero_id)
	_hud.show_health(hero.health, guard.health if guard else null, "BOSS_HEALTH")
	_exit.show_shut(Outcome.is_shut(_world.simulation))
	var result := Outcome.of(_world.simulation, _hero_id)
	if _descent.leads_down(_world.simulation):
		# The next floor is coming: this is no end.
		result = Outcome.Result.ONGOING
	_hud.show_result(result)
	_summary.follow(result, _tally, _world.simulation.seed_value, _times_path, _new_best)


func _show_run() -> void:
	_shown = _world.simulation
	_tally = _descent.tally_of(_shown, _hero_id)
	_new_best = false
	_summary.hide()
	# A press that was still held when the last run ended must not move the new hero.
	_pointer.release()
	_action.release()
	_hero.follow(_world, _hero_id)
	_marker.follow(_world, _hero_id)
	_view.follow(_world, _hero_id)
	_looks.show_look(_shown)
	_bodies.show_run(_world, _hero_id)
	_minimap.exit = _exit.show_run(_shown)
	_minimap.follow(_world, _hero_id)
	_sounds.follow(_world, _hero_id)
	_sounds.goes_on = _shown == _descent.simulation and not _descent.rules.is_last()
	_loot.follow(_world, _hero_id)
	_chests.follow(_world, _hero_id)
	_show_light()


## The bodies glow, so that they stand out also far from a torch. A run of another scene has no
## rooms here, and so it may get few torches or none.
func _show_light() -> void:
	_torches.show_floor(_view.map(), _descent.rooms_of(_shown), _shown.seed_value)
	for bodies: Node in [_hero, _bodies, _chests]:
		Glow.on(bodies)
