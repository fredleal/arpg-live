class_name RunKeeper
extends Node
## Keeps the run of the published game when the player leaves the page, and deletes it when the
## run ends or another one is chosen on the title or for a link.

## The player chose to go on with a kept run that can: `go_on` puts it into the world.
signal chosen(left: KeptRun)

## Where the run is kept, set before the keeper enters the tree.
var path := ""

var _world: World
## The run that `begin` or `go_on` got. No other one is kept, such as an opened situation.
var _descent: DungeonDescent
var _chosen := false
var _worn: Array[Item] = []
## The floor of `_descent` that `_places` is of, and the tiles the hero was on there.
var _floor: Simulation
var _places: Dictionary[Vector2, bool] = {}
## Whether what is kept is the run of now.
var _is_kept := false
## The menu that offers the kept run, or null before `offer`.
var _menu: GameMenu
var _tab := TabWatch.new()


func _init(world: World, save_path: String) -> void:
	name = "RunKeeper"
	process_mode = PROCESS_MODE_ALWAYS
	path = save_path.get_base_dir().path_join("kept_run.json")
	_world = world
	_world.ticked.connect(_on_tick)


func _ready() -> void:
	_tab.start(keep)


func _exit_tree() -> void:
	_tab.stop()


func _notification(what: int) -> void:
	var left := [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]
	if what in left or what == NOTIFICATION_WM_CLOSE_REQUEST:
		keep()


## Follows the run of `descent`, which has just begun with a hero wearing `worn`.
func begin(descent: DungeonDescent, chosen_seed: bool, worn: Array[Item]) -> void:
	_descent = descent
	_chosen = chosen_seed
	_worn = worn.duplicate()
	_floor = null
	_is_kept = false


## A run that has not begun, or is over, is not kept: what was kept before stays.
func keep() -> void:
	if _descent == null or _world.simulation != _descent.simulation:
		return
	var run := _descent.simulation
	var fresh := run.tick_count == 0 and _descent.rules.floor_number == 1
	if fresh or Outcome.of(run, Outcome.HERO) != Outcome.Result.ONGOING:
		return
	KeptStore.write(path, _as_kept().write())
	_is_kept = true


func drop() -> void:
	KeptStore.remove(path)
	_is_kept = false


## Puts `left` into the world as the run of `descent`. Returns the id of the hero.
func go_on(descent: DungeonDescent, left: KeptRun) -> int:
	begin(descent, left.chosen, left.worn)
	var hero_id := descent.resume(_world, left.simulation, left.floor_number, left.tally)
	_floor = left.simulation
	_places.clear()
	for place in left.places:
		_places[place] = true
	_is_kept = true
	return hero_id


## Makes the title of `menu` offer the kept run, and drops it when another run is chosen there.
func offer(menu: GameMenu) -> void:
	_menu = menu
	var text := KeptStore.read(path)
	menu.offers_kept_run = not text.is_empty()
	menu.kept_class = _class_of(text)
	menu.kept_run_chosen.connect(_open.bind(menu))
	menu.play_chosen.connect(_replace.bind(menu))
	menu.new_dungeon_chosen.connect(_replace.bind(menu))
	menu.link_seed_chosen.connect(_replace.bind(menu))
	menu.seed_chosen.connect(func(_seed: int) -> void: _replace(menu))


func _as_kept() -> KeptRun:
	var run := KeptRun.new()
	run.seed_value = _descent.seed_value
	run.chosen = _chosen
	run.worn = _worn
	run.floor_number = _descent.rules.floor_number
	run.tally = _descent.tally
	run.places.assign(_places.keys())
	run.simulation = _descent.simulation
	return run


## The class of the run in `text`, or "" for a run that cannot go on.
static func _class_of(text: String) -> String:
	if text.is_empty():
		return ""
	var left := KeptRun.read(text)
	if not left.refusal.is_empty():
		return ""
	var id := left.simulation.hero_class
	return id if not id.is_empty() else HeroClasses.WARRIOR


## A run that cannot go on is deleted, and the title says why.
func _open(menu: GameMenu) -> void:
	menu.offers_kept_run = false
	var left := KeptRun.read(KeptStore.read(path))
	if left.refusal.is_empty():
		chosen.emit(left)
		return
	menu.notice = left.refusal
	drop()


func _replace(menu: GameMenu) -> void:
	menu.offers_kept_run = false
	drop()


func _on_tick(_events: Array[SimEvent]) -> void:
	if _descent == null or _world.simulation != _descent.simulation:
		return
	# From now on "Continue" on the title means this run, not an older kept one.
	if _menu:
		_menu.offers_kept_run = false
	if _floor != _descent.simulation:
		_floor = _descent.simulation
		_places.clear()
	_places[_floor.actor(Outcome.HERO).position.floor() + Vector2.ONE / 2] = true
	# A floor that is won and leads down is not the end of the run.
	var over := Outcome.of(_floor, Outcome.HERO) != Outcome.Result.ONGOING
	if _is_kept and over and not _descent.leads_down(_floor):
		drop()
