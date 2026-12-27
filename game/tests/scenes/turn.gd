extends "res://features/dungeon/dungeon_game.gd"
## The whole game with an enemy next to the hero, to turn the screen in the middle of a fight.
## `tools/web/turn.mjs` reads from the page what is on the screen.

const ENEMY: ActorStats = preload("res://features/enemy/enemy.tres")
## A folder of its own, because the kept run lies beside the save (`RunKeeper`).
const FOLDER := "user://turn_test"
## In meters, from the hero.
const ENEMY_AWAY := Vector2(2.5, -1.5)

var _page: Array[JavaScriptObject] = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	save_path = FOLDER.path_join("save.json")
	shows_title = false
	super()
	if OS.has_feature("web"):
		_page = PageCalls.listen({"turnState": _answer})
	# Its button back to the menu would lie over the pause.
	Navigator.hide()


func _exit_tree() -> void:
	Navigator.show()


func _is_published() -> bool:
	return true


## The hero cannot lose while the page takes its time.
func _process(delta: float) -> void:
	super(delta)
	_world.simulation.actor(_hero_id).health.restore()


func _show_floor(hero_id: int) -> void:
	var simulation := _world.simulation
	var from := simulation.actor(hero_id).position
	var at := Walking.slid(simulation, from, from + ENEMY_AWAY)
	simulation.hunt(simulation.add_actor(ENEMY, at), hero_id)
	super(hero_id)


func _answer(_arguments: Array) -> void:
	PageCalls.answer(get_tree(), "turnStateAnswer", _state())


func _state() -> Dictionary:
	var screen := get_viewport().get_visible_rect().size
	var hero := _world.simulation.actor(_hero_id)
	return {
		"screen": [screen.x, screen.y],
		"tick": _world.simulation.tick_count,
		"held": _world.is_held(),
		"order": hero.order,
		"hero": [hero.position.x, hero.position.y],
		"dashReady": 0 if hero.dash == null else hero.dash.ready,
		"paused": get_tree().paused,
		"tip": ($TurnGuard as TurnGuard).tip_is_shown(),
		"buttons": _buttons(),
	}


## Every button that is on the screen, by the name of its path, as `[x, y, width, height]`.
func _buttons() -> Dictionary:
	var shown := {}
	for each: Control in find_children("*", "Control", true, false):
		if (each is BaseButton or each is SkillButton) and each.is_visible_in_tree():
			var area := each.get_global_rect()
			var values := [area.position.x, area.position.y, area.size.x, area.size.y]
			shown[str(get_path_to(each))] = values
	return shown
