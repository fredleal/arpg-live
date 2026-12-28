extends GdUnitTestSuite
## A run of the published game: down the floors, to the boss on the last one.

const GAME := "res://features/dungeon/dungeon_game.tscn"
const POTION: Item = preload("res://features/potion/healing_potion.tres")


func test_an_open_exit_leads_to_the_next_floor_with_what_the_hero_wears() -> void:
	var path := _empty_path()
	var scene := _open_game(path)
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	_start(scene, world, 4)
	var coat: Item = load("res://features/loot/padded_coat.tres")
	world.simulation.actor(1).wear(coat)
	assert_str(_floor_text(scene)).is_equal(tr("FLOOR") % [1, 3])

	await _go_to_the_exit(scene, world)

	assert_str(_floor_text(scene)).is_equal(tr("FLOOR") % [2, 3])
	assert_int(world.simulation.seed_value).is_equal(4)
	assert_bool(world.paused).is_false()
	assert_bool(world.simulation.actor(1).worn.has(Item.Kind.ARMOR)).is_true()
	assert_bool((scene.find_child("End") as Button).visible).is_false()
	assert_int(PlayerSave.load_file(path).dungeons_won).is_equal(0)


func test_saved_potions_are_there_on_the_next_floor_but_not_in_a_new_run() -> void:
	var scene := _open_game(_empty_path())
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	_start(scene, world, 4)
	Potions.take(world.simulation.actor(1), POTION)
	Potions.take(world.simulation.actor(1), POTION)

	await _go_to_the_exit(scene, world)

	assert_str(_floor_text(scene)).is_equal(tr("FLOOR") % [2, 3])
	assert_int(world.simulation.actor(1).potions).is_equal(2)
	var button: Button = scene.scene().get_node("PotionButton/Drink")
	assert_str(button.text).starts_with(tr("POTION_BUTTON") % 2)

	world.send(SimCommand.kill(1))
	world.step()
	(scene.scene().get_node("Hud") as FightHud).restart_requested.emit()
	await scene.simulate_frames(2)
	(scene.scene().get_node("Town") as Town).entered.emit()
	await scene.simulate_frames(2)

	assert_int(world.simulation.actor(1).potions).is_equal(0)
	assert_str(button.text).starts_with(tr("POTION_BUTTON") % 0)


func test_the_run_is_won_on_the_last_floor() -> void:
	var path := _empty_path()
	var scene := _open_game(path)
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	_start(scene, world, 1)

	await _go_to_the_exit(scene, world)
	await _go_to_the_exit(scene, world)
	assert_int(world.simulation.exit_guard).is_not_equal(0)
	world.send(SimCommand.kill(world.simulation.exit_guard))
	await _go_to_the_exit(scene, world)

	assert_bool(world.paused).is_true()
	assert_bool((scene.find_child("End") as Button).visible).is_true()
	assert_int(PlayerSave.load_file(path).dungeons_won).is_equal(1)
	assert_int(PlayerSave.load_file(path).last_seed).is_equal(2)


func test_only_the_last_floor_has_the_sound_of_a_win() -> void:
	var scene := _open_game(_empty_path())
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	_start(scene, world, 4)
	var heard: Array[SoundMaker.Kind] = []
	var sounds: FightSounds = scene.scene().get_node("FightSounds")
	sounds.started.connect(func(kind: SoundMaker.Kind) -> void: heard.append(kind))

	await _go_to_the_exit(scene, world)
	await _go_to_the_exit(scene, world)
	assert_array(heard).not_contains([SoundMaker.Kind.WIN])
	world.send(SimCommand.kill(world.simulation.exit_guard))
	await _go_to_the_exit(scene, world)

	assert_array(heard).contains([SoundMaker.Kind.WIN])


func test_dying_on_a_lower_floor_ends_the_run() -> void:
	var scene := _open_game(_empty_path())
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	_start(scene, world, 5)
	await _go_to_the_exit(scene, world)

	world.send(SimCommand.kill(1))
	world.step()
	await scene.simulate_frames(2)
	(scene.scene().get_node("Hud") as FightHud).restart_requested.emit()
	await scene.simulate_frames(2)
	(scene.scene().get_node("Town") as Town).entered.emit()
	await scene.simulate_frames(2)

	assert_str(_floor_text(scene)).is_equal(tr("FLOOR") % [1, 3])
	assert_int(world.simulation.seed_value).is_equal(5)


func test_the_floor_label_does_not_cover_the_health_of_the_boss() -> void:
	var scene := scene_runner("res://tests/scenes/floor_3.tscn")
	await scene.simulate_frames(2)

	var boss: Label = scene.scene().get_node("Hud/EnemyHealth")
	var label: Label = scene.scene().get_node("Hud/Floor")
	assert_bool(boss.visible and label.visible).is_true()
	assert_bool(label.get_global_rect().intersects(boss.get_global_rect())).is_false()


func _start(scene: GdUnitSceneRunner, world: World, seed_value: int) -> void:
	world.allows_developer = true
	scene.scene().start(seed_value)


## Puts the hero on the exit of the floor that is played.
func _go_to_the_exit(scene: GdUnitSceneRunner, world: World) -> void:
	world.send(SimCommand.teleport(1, world.simulation.exit_point))
	world.step()
	await scene.simulate_frames(3)


func _floor_text(scene: GdUnitSceneRunner) -> String:
	var label: Label = scene.scene().get_node("Hud/Floor")
	return label.text if label.visible else ""


func _empty_path() -> String:
	var path := create_temp_dir("dungeon_floors").path_join("player.json")
	DirAccess.remove_absolute(path)
	return path


func _open_game(path: String) -> GdUnitSceneRunner:
	var game: Node = auto_free((load(GAME) as PackedScene).instantiate())
	game.save_path = path
	game.shows_title = false
	return scene_runner(game)


func test_each_floor_has_a_test_scene_that_opens_paused_on_it() -> void:
	for floor_number in range(1, 4):
		var scene := scene_runner("res://tests/scenes/floor_%d.tscn" % floor_number)
		await scene.simulate_frames(2)

		var world: World = scene.find_child("World")
		assert_bool(world.paused).is_true()
		assert_str(_floor_text(scene)).is_equal(tr("FLOOR") % [floor_number, 3])
