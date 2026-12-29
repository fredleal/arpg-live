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


func test_leaving_from_the_pause_brings_the_hero_back_with_what_it_wears() -> void:
	await _enter()
	_world.simulation.actor(Outcome.HERO).wear(COAT)
	_world.step()

	var menu: GameMenu = _game.get_node("Menu")
	menu.open_pause()
	(menu.find_child("Town", true, false) as Button).pressed.emit()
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
	assert_str((talk.get_node("Said") as Label).text).is_equal("VILLAGER_2")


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


func test_the_offer_is_read_before_paying_and_talking_again_buys() -> void:
	var save := PlayerSave.load_file(_path)
	save.purse.gold = GoldData.TABLE.potion_price
	save.save_file(_path)
	await _choose("warrior")
	var talk: TownTalk = _town.get_node("Talk")
	_world.send(SimCommand.teleport(Outcome.HERO, TownSquare.VILLAGERS[1] + Vector2(-1, 0)))
	_world.step()
	await _runner.simulate_frames(2)

	talk.talk()
	var offer: Label = talk.get_node("Offer")
	assert_str(offer.text).contains(str(GoldData.TABLE.potion_price))
	assert_bool(PlayerSave.load_file(_path).purse.potion).is_false()
	talk.talk()

	assert_bool(PlayerSave.load_file(_path).purse.potion).is_true()
	assert_int(PlayerSave.load_file(_path).purse.gold).is_equal(0)


func test_a_run_starts_with_the_forged_weapon_and_the_bought_potion() -> void:
	var save := PlayerSave.load_file(_path)
	save.purse.forge = 2
	save.purse.potion = true
	save.save_file(_path)

	await _enter()

	var hero := _world.simulation.actor(Outcome.HERO)
	assert_int(hero.potions).is_equal(1)
	var added := 2 * GoldData.TABLE.forge_damage
	assert_int(hero.damage(hero.attack)).is_equal(hero.attack.damage + added)
