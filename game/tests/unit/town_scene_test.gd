extends GdUnitTestSuite
## The town of the published game: from the choice of class through the square into the church and
## back, with what the hero wears.

const GAME := "res://features/dungeon/dungeon_game.tscn"
const COAT: Item = preload("res://features/loot/padded_coat.tres")

var _path: String
var _runner: GdUnitSceneRunner
var _game: Node
var _world: World
var _town: Town


func before_test() -> void:
	_path = create_temp_dir("town").path_join("player.json")
	DirAccess.remove_absolute(_path)
	DirAccess.remove_absolute(_path.get_base_dir().path_join("kept_run.json"))
	_game = auto_free((load(GAME) as PackedScene).instantiate())
	_game.save_path = _path
	_runner = scene_runner(_game)
	_world = _game.get_node("World")
	_town = _game.get_node("Town")
	_world.allows_developer = true
	await _runner.simulate_frames(2)


func test_after_the_choice_of_class_the_hero_stands_in_the_square_without_skills() -> void:
	await _choose("mage")

	assert_bool(_town.is_open()).is_true()
	assert_str(_world.simulation.hero_class).is_equal("mage")
	assert_int(_world.simulation.actors().size()).is_equal(1)
	assert_bool((_game.get_node("Skills") as CanvasLayer).visible).is_false()
	assert_bool((_game.get_node("Attack") as CanvasLayer).visible).is_false()
	assert_bool((_game.get_node("Hud/HeroHealth") as Label).visible).is_false()
	assert_bool((_game.get_node("Hud/End") as Button).visible).is_false()


func test_no_victory_is_heard_in_the_square() -> void:
	var heard: Array[SoundMaker.Kind] = []
	var sounds: FightSounds = _game.get_node("FightSounds")
	sounds.started.connect(func(kind: SoundMaker.Kind) -> void: heard.append(kind))

	await _choose("warrior")
	await _runner.simulate_frames(5)

	assert_array(heard).not_contains([SoundMaker.Kind.WIN])


func test_walking_through_the_door_starts_the_run() -> void:
	await _choose("warrior")

	_world.send(SimCommand.move(Outcome.HERO, TownSquare.DOOR))
	for tick in 300:
		if not _town.is_open():
			break
		await _runner.simulate_frames(1)

	assert_bool(_town.is_open()).is_false()
	assert_int(_world.simulation.actors().size()).is_greater(1)
	assert_bool((_game.get_node("Hud/HeroHealth") as Label).visible).is_true()
	assert_bool((_game.get_node("Attack") as CanvasLayer).visible).is_true()


func test_a_loss_brings_the_hero_back_with_what_it_wears() -> void:
	await _enter()
	_world.simulation.actor(Outcome.HERO).wear(COAT)

	_world.send(SimCommand.kill(Outcome.HERO))
	_world.step()
	await _runner.simulate_frames(2)
	(_game.get_node("Hud") as FightHud).restart_requested.emit()
	await _runner.simulate_frames(2)

	_assert_home_with_the_coat()


func test_a_win_brings_the_hero_back_with_what_it_wears() -> void:
	await _choose("warrior")
	_game.start(1, DungeonDescent.FLOORS.count())
	_world.simulation.actor(Outcome.HERO).wear(COAT)

	_world.send(SimCommand.kill(_world.simulation.exit_guard))
	_world.send(SimCommand.teleport(Outcome.HERO, _world.simulation.exit_point))
	_world.step()
	await _runner.simulate_frames(2)
	(_game.get_node("Hud") as FightHud).restart_requested.emit()
	await _runner.simulate_frames(2)

	_assert_home_with_the_coat()


## The light of the last floor must not follow the hero home.
func test_the_square_keeps_its_own_light_after_a_deep_floor() -> void:
	await _choose("warrior")
	var before := _light_of_the_place()
	_game.start(1, DungeonDescent.FLOORS.count())
	await _runner.simulate_frames(2)
	assert_array(_light_of_the_place()).is_not_equal(before)

	await _die()

	assert_bool(_town.is_open()).is_true()
	assert_array(_light_of_the_place()).is_equal(before)


func test_leaving_from_the_pause_brings_the_hero_back_with_what_it_wears() -> void:
	await _enter()
	_world.simulation.actor(Outcome.HERO).wear(COAT)
	_world.step()

	var menu: GameMenu = _game.get_node("Menu")
	menu.open_pause()
	(menu.find_child("Town", true, false) as Button).pressed.emit()
	(menu.find_child("Leave", true, false) as Button).pressed.emit()
	await _runner.simulate_frames(2)

	_assert_home_with_the_coat()
	menu.open_pause()
	assert_object(menu.find_child("Town", true, false)).is_null()


func test_a_villager_talks_to_a_hero_who_is_near() -> void:
	await _choose("archer")
	var talk: TownTalk = _town.get_node("Talk")
	assert_bool((talk.get_node("Button") as Control).visible).is_false()

	_world.send(SimCommand.teleport(Outcome.HERO, TownSquare.VILLAGERS[1] + Vector2(-1, 0)))
	_world.step()
	await _runner.simulate_frames(2)
	talk.talk()

	assert_bool((talk.get_node("Button") as Control).visible).is_true()
	assert_bool((talk.get_node("Said") as Label).visible).is_true()
	assert_str((talk.get_node("Said") as Label).text).is_equal(_line(StoryMemory.FIRST, 1, 0))
	talk.talk()
	assert_str((talk.get_node("Said") as Label).text).is_equal(_line(StoryMemory.FIRST, 1, 1))


func test_the_demon_speaks_after_the_first_death_until_the_hero_walks_on() -> void:
	await _enter()
	await _die()
	var talk: TownTalk = _town.get_node("Talk")
	var said: Label = talk.get_node("Said")
	assert_bool(said.visible).is_true()
	assert_str(said.text).is_equal(TownTalk.STORY.demon_line)

	_world.send(SimCommand.teleport(Outcome.HERO, TownSquare.VILLAGERS[0] + Vector2(1, 0)))
	_world.step()
	await _runner.simulate_frames(2)
	assert_bool(said.visible).is_false()
	talk.talk()

	assert_str(said.text).is_equal(_line(StoryMemory.DEATH, 0, 0))
	await _enter()
	await _die()
	assert_bool(said.visible).is_false()


func _light_of_the_place() -> Array[Color]:
	var light: Node3D = _game.get_node("DungeonLight")
	var place := (light.get_node("Environment") as WorldEnvironment).environment
	var carried := (light.get_node("HeroLight") as OmniLight3D).light_color
	return [place.background_color, place.ambient_light_color, carried]


func _line(moment: String, villager: int, turn: int) -> String:
	return TownTalk.STORY.lines_for(moment, villager)[turn]


func _die() -> void:
	_world.send(SimCommand.kill(Outcome.HERO))
	_world.step()
	await _runner.simulate_frames(2)
	(_game.get_node("Hud") as FightHud).restart_requested.emit()
	await _runner.simulate_frames(2)


func _choose(id: String) -> void:
	var menu: GameMenu = _game.get_node("Menu")
	menu.show_screen(GameMenu.Screen.CHOICE)
	(menu.find_child(id, true, false) as Button).pressed.emit()
	await _runner.simulate_frames(2)


func _enter() -> void:
	await _choose("warrior")
	_town.entered.emit()
	await _runner.simulate_frames(2)


func _assert_home_with_the_coat() -> void:
	assert_bool(_town.is_open()).is_true()
	assert_bool(_world.simulation.actor(Outcome.HERO).worn.has(Item.Kind.ARMOR)).is_true()
	assert_bool(PlayerSave.load_file(_path).worn.is_empty()).is_false()
