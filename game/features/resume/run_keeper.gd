class_name RunKeeper
extends Node
## Keeps the run of the published game when the player leaves the page, and deletes it when the
## run ends or another one is chosen on the title or for a link.

## The player chose to go on with a kept run that can: `go_on` puts it into the world.
signal chosen(left: KeptRun)

## Where the run of the warrior is kept, set before the keeper enters the tree (`ClassSave`).
var path := ""
## The save of the warrior, which gets the gold of a run that is thrown away.
var _save_path := ""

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
## The class of the run that is chosen next, whose kept run it ends.
var _next := ""


func _init(world: World, save_path: String) -> void:
	name = "RunKeeper"
	process_mode = PROCESS_MODE_ALWAYS
	_save_path = save_path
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
	KeptStore.write(_file(_id()), _as_kept().write())
	_is_kept = true
	if _menu and not _menu.kept.has(_id()):
		_menu.kept.append(_id())


## Whether another run of the class would leave a hunted hero, in the run that is played or in
## the kept one. The player is told before.
func is_hunted(id: String) -> bool:
	var running := _menu != null and _menu.running_class == id
	if running and _descent != null and _world.simulation == _descent.simulation:
		return not _chosen and DeathDice.is_hunted(_descent.simulation)
	var text := KeptStore.read(_file(id))
	if running or text.is_empty():
		return false
	var left := KeptRun.read(text)
	return left.refusal.is_empty() and not left.chosen and DeathDice.is_hunted(left.simulation)


## Deletes the kept run of the class.
func drop(id: String) -> void:
	KeptStore.remove(_file(id))
	if _menu:
		_menu.kept.erase(id)
	if _descent and id == _id():
		_is_kept = false


func _file(id: String) -> String:
	return ClassSave.path(path, id)


## The class of the run that is followed.
func _id() -> String:
	return _descent.hero_class.id()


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


## Makes the title of `menu` offer the kept runs, and drops one when its class starts another.
func offer(menu: GameMenu) -> void:
	_menu = menu
	_next = menu.link_class
	for each: HeroClass in menu.classes:
		if not KeptStore.read(_file(each.id())).is_empty():
			menu.kept.append(each.id())
	menu.kept_run_chosen.connect(_open)
	menu.class_chosen.connect(_turn_to)
	menu.play_chosen.connect(replace)
	menu.new_dungeon_chosen.connect(replace)
	menu.link_seed_chosen.connect(replace)
	menu.seed_chosen.connect(func(_seed: int) -> void: replace())
	menu.erased.connect(_forget)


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


## Another class is about to play: the run of this one stays for later.
func _turn_to(id: String) -> void:
	if _descent and id != _id():
		keep()
	_next = id


## A run that cannot go on is deleted, and the title says why.
func _open(id: String) -> void:
	_turn_to(id)
	var left := KeptRun.read(KeptStore.read(_file(id)))
	if left.refusal.is_empty():
		_menu.kept.erase(id)
		# It is now the class played last.
		_menu.last_class = id
		PlayerSave.keep_option("class", id, _menu.options_path)
		chosen.emit(left)
		return
	_menu.notice = left.refusal
	drop(id)


## The class that was chosen starts another run: its kept one ends.
func replace() -> void:
	var kept := KeptStore.read(_file(_next))
	KeptRun.pay_leaving(kept, ClassSave.path(_save_path, _next))
	drop(_next)


## The run of an erased class goes with its progress.
func _forget(id: String) -> void:
	if _descent and id == _id():
		_descent = null
	drop(id)
	if _menu.running_class == id:
		_menu.running_class = ""


func _on_tick(_events: Array[SimEvent]) -> void:
	if _descent == null or _world.simulation != _descent.simulation:
		return
	# From now on "Continue" on the title means this run, not an older kept one.
	if _menu:
		_menu.kept.erase(_id())
	if _floor != _descent.simulation:
		_floor = _descent.simulation
		_places.clear()
	_places[_floor.actor(Outcome.HERO).position.floor() + Vector2.ONE / 2] = true
	# A floor that is won and leads down is not the end of the run.
	var over := Outcome.of(_floor, Outcome.HERO) != Outcome.Result.ONGOING
	if _is_kept and over and not _descent.leads_down(_floor):
		drop(_id())
