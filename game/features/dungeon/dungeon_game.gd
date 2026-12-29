extends DungeonViews
## The published game: the hero fights down the floors of a seed to the exit of the last one. On the
## web, `?seed=<number>` chooses the run.

## Where the progress is kept. Only the published game keeps it, not the test scenes made of it.
var save_path := PlayerSave.PATH
## Whether the published game begins on its title. Other tests of the game turn it off.
var shows_title := true
## What the address says after the `?`. A browser gives it, and tests set it.
var address_query := BrowserAddress.new().query() if OS.has_feature("web") else ""

var _progress: DungeonProgress
## The class of the run that is played.
var _class: HeroClass
## The run that `start` began, until it is won: no other run counts, such as an opened situation.
var _own: Simulation
## Where best times are kept, also with `?seed=`, or "" when they are not.
var _times_path := ""
## Null in the test scenes made of the game.
var _keeper: RunKeeper

@onready var _seed_label: Label = $Hud/Seed
@onready var _floor_label: Label = $Hud/Floor
@onready var _hud: FightHud = $Hud
@onready var _menu: GameMenu = $Menu


func _ready() -> void:
	var query := address_query
	_world.opens_any_run = true
	_world.ticked.connect(_on_tick)
	_orders.world = _world
	_effects.follow(_world)
	_hud.shows_message = false
	_hud.restart_requested.connect(_on_restart_requested)
	var published := _is_published()
	_set_up_light(query)
	_times_path = save_path if published else ""
	_class = HeroClasses.in_query(query)
	($Hints as Hints).path = _times_path
	($TurnGuard as TurnGuard).path = _times_path
	_progress = DungeonProgress.open(query, _own_file(_times_path))
	if published:
		_keeper = RunKeeper.new(_world, save_path)
		add_child(_keeper)
	start(_progress.seed_value)
	# Test scenes made of the game keep `Esc` for the way back to their menu.
	if published:
		_set_up_menu(query)
	else:
		_menu.queue_free()


## A test scene may say it is, to be the whole game.
func _is_published() -> bool:
	return scene_file_path == ProjectSettings.get_setting("application/run/main_scene")


func _process(_delta: float) -> void:
	if _world.simulation != _shown:
		_show_run()
	_show_state()


## Begins the run of `seed_value` with what the hero has kept, on its first floor. Test scenes can
## begin further down.
func start(seed_value: int, floor_number: int = 1) -> void:
	_progress.seed_value = seed_value
	_menu_runs("")
	_descent = DungeonDescent.new(seed_value, _class, address_query)
	_descent.rules.floor_number = floor_number
	_show_floor(_descent.enter(_world, _progress.brought(), _progress.forge()))
	SkillLocks.lock_first_run(_own_file(_times_path), _world.simulation.actor(_hero_id))
	if _keeper:
		_keeper.begin(_descent, _progress.is_chosen(), _progress.worn)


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
	if not BrowserAddress.parameter(query, "class").is_empty():
		_menu.last_class = _class.id()
	_menu.class_chosen.connect(_on_class_chosen)
	_menu.play_chosen.connect(_on_play.bind(query))
	_menu.new_dungeon_chosen.connect(_on_new_dungeon)
	_menu.seed_chosen.connect(_on_seed_chosen)
	# A press held since before the pause is over.
	_menu.closed.connect(_pointer.release)
	_menu.closed.connect(_action.release)
	_menu.closed.connect(($Heavy as HeroHeavy).release)
	_keeper.chosen.connect(_on_kept_run)
	_menu.link_class = _class.id()
	_keeper.offer(_menu)
	var first := LinkQuestion.first_screen(query, _menu.kept.has(_class.id()))
	if shows_title and first != GameMenu.Screen.NONE:
		_menu.show_screen(first)


func _on_kept_run(kept: KeptRun) -> void:
	_class = HeroClasses.named(kept.simulation.hero_class)
	_progress = DungeonProgress.resume(kept, _own_file(save_path))
	_descent = DungeonDescent.new(kept.seed_value)
	_show_floor(_keeper.go_on(_descent, kept))
	($Heavy as HeroHeavy).drop_left_over()
	_menu_runs(_class.id())
	_minimap.remember(kept.places)


func _on_class_chosen(id: String) -> void:
	_class = HeroClasses.named(id)


func _on_play(query: String) -> void:
	_progress = DungeonProgress.open(query, _own_file(save_path))
	start(_progress.seed_value)


## The file of the class that plays, in place of the warrior's file `base`.
func _own_file(base: String) -> String:
	return ClassSave.path(base, _class.id())


## What the title offers to go on with. The test scenes made of the game have no menu.
func _menu_runs(id: String) -> void:
	if is_instance_valid(_menu) and _keeper:
		_menu.running_class = id


func _on_new_dungeon() -> void:
	_progress = DungeonProgress.open("", _own_file(save_path))
	_progress.skip()
	start(_progress.seed_value)


## As `?seed=` does: the kept progress is neither read nor written.
func _on_seed_chosen(seed_value: int) -> void:
	_progress = DungeonProgress.open("?seed=%d" % seed_value, _own_file(save_path))
	start(_progress.seed_value)


## After a win the progress is at the next dungeon, after a loss still at the same one.
func _on_restart_requested() -> void:
	start(_progress.seed_value)


## The hero stays at the exit: an enemy must not kill the winner.
func _on_tick(_events: Array[SimEvent]) -> void:
	_tally.add_tick(_world.simulation)
	var result := Outcome.of(_world.simulation, _hero_id)
	var goes_on := result == Outcome.Result.ONGOING or _descent.leads_down(_world.simulation)
	_menu_runs(_class.id() if goes_on else "")
	if result == Outcome.Result.WON:
		_world.paused = true
		if _descent.leads_down(_world.simulation):
			# Later: the run of the world must not change while it ticks.
			_descend.call_deferred()
			return
	if result != Outcome.Result.ONGOING and _world.simulation == _own:
		_end_own_run(result)


func _end_own_run(result: Outcome.Result) -> void:
	_own = null
	SkillLocks.end_run(_own_file(_times_path))
	if result == Outcome.Result.WON:
		_progress.win(_world.simulation.actor(_hero_id), _world.simulation.gold.held)
		var seed_value := _world.simulation.seed_value
		_new_best = PlayerSave.keep_time(_own_file(_times_path), seed_value, _tally.ticks)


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
	_summary.follow(result, _tally, _world.simulation.seed_value, _own_file(_times_path), _new_best)
