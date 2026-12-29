extends "res://features/dungeon/dungeon_game.gd"
## The published game with its town: the choice of class leads to the square, the door of the
## church starts the run, and after a win, a loss or leaving the hero is back in the square.

@onready var _town: Town = $Town
@onready var _fate: FateScreen = $FateScreen


func _ready() -> void:
	_fate.world = _world
	_town.entered.connect(_on_entered)
	super()


func _set_up_menu(query: String) -> void:
	super(query)
	_menu.town_chosen.connect(_on_leave)
	# A seed link goes past the town: the roll of the run it ends is shown over its own.
	_menu.link_seed_chosen.connect(_show_fate)


func _show_run() -> void:
	super()
	if _town.is_open():
		_town.dress()
		# Nothing is won by arriving here, so no victory is heard.
		_sounds.goes_on = true
	else:
		_town.close()
		# The result stays saved, for the next visit to the square.
		_fate.hide()


func _show_state() -> void:
	if not _town.is_open():
		super()


func _on_tick(events: Array[SimEvent]) -> void:
	# Nothing is won or counted in the square.
	if not _town.is_open():
		super(events)


func _end_own_run(result: Outcome.Result) -> void:
	var hero := _world.simulation.actor(_hero_id)
	var first := SkillLocks.is_first_run(_own_file(_times_path))
	_summary.news = RunNews.lines(_progress.worn, hero, not _progress.is_chosen(), first)
	if result == Outcome.Result.LOST:
		_keep_what_it_has()
	StoryMemory.end_run(_times_path, result)
	super(result)


func _on_play(query: String) -> void:
	_abandon()
	_progress = _open_progress(query)
	_go_to_town()


func _on_new_dungeon() -> void:
	_abandon()
	_progress = _open_progress("")
	_progress.skip()
	_go_to_town()


func _on_seed_chosen(seed_value: int) -> void:
	_abandon()
	_progress = _open_progress("?seed=%d" % seed_value)
	_go_to_town()


func _on_restart_requested() -> void:
	# The test scenes made of the game have no town to go back to.
	if _is_published():
		_go_to_town()
	else:
		super()


## The player leaves the church: the run is over, and its kept copy with it.
func _on_leave() -> void:
	_give_up()
	_keeper.drop(_class.id())
	_go_to_town()


func _on_entered() -> void:
	start(_progress.seed_value)


## Another run takes the place of the one of this class, running or kept: that one is paid for
## before the progress is read.
func _abandon() -> void:
	_give_up()
	if _keeper:
		_keeper.replace()


## A run that is left unfinished still gives its hero what it wears now.
func _give_up() -> void:
	if _world.simulation == _own and not _menu.running_class.is_empty():
		_keep_what_it_has()


func _keep_what_it_has() -> void:
	var run := _world.simulation
	# A run left for another class stays kept, and pays its gold when it is over.
	var over := run.hero_class == _class.id()
	var fallen: Variant = run.seed_value if over and DeathDice.costs(run) else null
	_progress.keep_worn(run.actor(_hero_id), run.gold.held if over else 0, over, fallen)
	# Its gold is paid: a kept copy must not pay it again.
	if over:
		_keeper.drop(_class.id())


func _go_to_town() -> void:
	# Test scenes made of the game sell nothing from the player's save.
	# Nor before a chosen seed, whose run would not get what was bought.
	_town.shop_path = "" if _progress.is_chosen() else _own_file(_times_path)
	_menu_runs("")
	_own = null
	_hero_id = _town.open(_world, _class, _progress.worn)
	_orders.actor_id = _hero_id
	_town.tell(StoryMemory.moment(_times_path), StoryMemory.take_demon_line(_times_path))
	_world.paused = false
	_hero.basis = Basis.IDENTITY
	_hud.show_result(Outcome.Result.ONGOING)
	_show_run()
	_show_fate()


## Later: a kept run that is replaced is paid for after this. A chosen seed rolls nothing, but
## still shows what is not yet seen.
func _show_fate() -> void:
	_fate.show_fate.call_deferred(_own_file(_times_path))
