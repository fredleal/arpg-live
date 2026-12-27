extends GdUnitTestSuite
## What the tests of the kept run do with the game.

const GAME := "res://features/dungeon/dungeon_game.tscn"

var _path: String


func before_test() -> void:
	var folder := create_temp_dir("resume_run")
	_path = folder.path_join("player.json")
	DirAccess.remove_absolute(_path)
	DirAccess.remove_absolute(_kept_path())


func after_test() -> void:
	get_tree().paused = false


## Kills every enemy and puts the hero on the exit.
func _win(game: Node) -> void:
	var simulation := _world(game).simulation
	for each: SimActor in simulation.actors():
		if each.id != 1:
			_world(game).send(SimCommand.kill(each.id))
	_world(game).send(SimCommand.teleport(1, simulation.exit_point))
	_world(game).step()
	assert_int(Outcome.of(simulation, 1)).is_equal(Outcome.Result.WON)


## What a scene removed is freed with the next frame, so that goes by first.
func _close(game: Node) -> void:
	await get_tree().process_frame
	game.free()


func _kept_path() -> String:
	return _path.get_base_dir().path_join("kept_run.json")


## `address_query` is what a browser would have in the address.
func _open(address_query := "") -> Node:
	get_tree().paused = false
	var game: Node = auto_free((load(GAME) as PackedScene).instantiate())
	game.save_path = _path
	game.address_query = address_query
	add_child(game)
	return game


## The hero walks to the closest enemy and fights it, one tick at a time, without waiting.
func _play(game: Node, ticks: int) -> void:
	var world := _world(game)
	_menu(game).show_screen(GameMenu.Screen.NONE)
	var simulation := world.simulation
	var enemy := simulation.actors()[1]
	world.send(SimCommand.attack(1, enemy.id))
	for tick in ticks:
		world.step()


func _leave(game: Node) -> void:
	game.get_node("RunKeeper").notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)


func _world(game: Node) -> World:
	return game.get_node("World")


func _menu(game: Node) -> GameMenu:
	return game.get_node("Menu")


func _button(game: Node, button_name: String) -> Button:
	return _menu(game).find_child(button_name, true, false)
