extends GdUnitTestSuite
## The published game with a save of its own, for the tests of the dice of death.

const GAME := "res://features/dungeon/dungeon_game.tscn"

var _path: String
var _runner: GdUnitSceneRunner
var _game: Node
var _world: World


func before_test() -> void:
	_path = create_temp_dir("town_death").path_join("player.json")
	DirAccess.remove_absolute(_path)
	DirAccess.remove_absolute(_path.get_base_dir().path_join("kept_run.json"))
	await _open()


func _hunt() -> void:
	_world.step()
	var enemy: SimActor = _world.simulation.actors()[1]
	enemy.prey = Outcome.HERO
	enemy.memory = SimActor.Memory.SEES


func _saved() -> PlayerSave:
	return PlayerSave.load_file(_path)


func _open(query := "") -> void:
	_game = auto_free((load(GAME) as PackedScene).instantiate())
	_game.save_path = _path
	_game.address_query = query
	_runner = scene_runner(_game)
	_world = _game.get_node("World")
	await _runner.simulate_frames(2)


func _choose(id: String) -> void:
	var menu: GameMenu = _game.get_node("Menu")
	menu.play(
		func() -> void:
			menu.class_chosen.emit(id)
			menu.play_chosen.emit()
	)
	await _runner.simulate_frames(2)


func _enter() -> void:
	await _choose("warrior")
	(_game.get_node("Town") as Town).entered.emit()
	await _runner.simulate_frames(2)
