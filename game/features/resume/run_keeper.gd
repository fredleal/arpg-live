class_name RunKeeper
extends Node
## Keeps the run of the published game when the player leaves the page, and deletes it when the
## run ends or another one is chosen on the title.

## Where the run is kept, set before the keeper enters the tree.
var path := ""

var _world: World
## The run that `begin` got. No other one is kept, such as an opened situation.
var _own: Simulation
var _hero_id: int
var _chosen := false
var _worn: Array[Item] = []
## Whether what is kept is the run of now.
var _is_kept := false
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
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		keep()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		keep()


## Records the run that the world has just started. Call it before its first tick.
func begin(hero_id: int, chosen_seed: bool, worn: Array[Item]) -> void:
	_world.record()
	_own = _world.simulation
	_hero_id = hero_id
	_chosen = chosen_seed
	_worn = worn.duplicate()
	_is_kept = false


## A run that has not begun, or is over, is not kept: what was kept before stays.
func keep() -> void:
	if _world.simulation != _own or _own.tick_count == 0:
		return
	if Outcome.of(_own, _hero_id) != Outcome.Result.ONGOING:
		return
	var text := KeptRun.write(_world.recording(), StateHash.of(_own), _chosen, _worn)
	KeptStore.write(path, text)
	_is_kept = true


func kept() -> KeptRun:
	return KeptRun.read(KeptStore.read(path))


func drop() -> void:
	KeptStore.remove(path)
	_is_kept = false


## Brings the run of the world, just begun as `kept_run` began, to where it was left, and counts
## it in `tally`. Returns the tiles the hero was on, or nothing when the state is not the same.
func go_on(kept_run: KeptRun, tally: RunTally) -> Array:
	var tiles := {}
	var seen := func() -> void:
		tally.add_tick(_world.simulation)
		tiles[_world.simulation.actor(_hero_id).position.floor()] = true
	_world.catch_up(kept_run.commands, kept_run.ticks, seen)
	_is_kept = StateHash.of(_world.simulation) == kept_run.state_hash
	return tiles.keys() if _is_kept else []


## Makes the title of `menu` offer the kept run, and drops it when another run is chosen there.
func offer(menu: GameMenu) -> void:
	menu.offers_kept_run = not KeptStore.read(path).is_empty()
	menu.new_dungeon_chosen.connect(_replace.bind(menu))
	menu.seed_chosen.connect(func(_seed: int) -> void: _replace(menu))


func _replace(menu: GameMenu) -> void:
	menu.offers_kept_run = false
	drop()


func _on_tick(_events: Array[SimEvent]) -> void:
	if _is_kept and _world.simulation == _own:
		if Outcome.of(_own, _hero_id) != Outcome.Result.ONGOING:
			drop()
