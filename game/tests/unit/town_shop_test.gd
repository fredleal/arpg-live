extends GdUnitTestSuite
## Buying in the town of the published game, and what a run then starts with.

const GAME := "res://features/dungeon/dungeon_game.tscn"

var _path: String
var _runner: GdUnitSceneRunner
var _game: Node
var _world: World
var _town: Town


func before_test() -> void:
	_path = create_temp_dir("town_shop").path_join("player.json")
	DirAccess.remove_absolute(_path)
	DirAccess.remove_absolute(_path.get_base_dir().path_join("kept_run.json"))
	_game = auto_free((load(GAME) as PackedScene).instantiate())
	_game.save_path = _path
	_runner = scene_runner(_game)
	_world = _game.get_node("World")
	_town = _game.get_node("Town")
	_world.allows_developer = true
	await _runner.simulate_frames(2)


func test_the_offer_is_read_before_the_button_that_buys_pays() -> void:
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
	talk.buy()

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


func test_the_skill_button_of_a_gamepad_buys_from_the_offer() -> void:
	var save := PlayerSave.load_file(_path)
	save.purse.gold = GoldData.TABLE.potion_price
	save.save_file(_path)
	await _choose("warrior")
	var talk: TownTalk = _town.get_node("Talk")
	_world.send(SimCommand.teleport(Outcome.HERO, TownSquare.VILLAGERS[1] + Vector2(-1, 0)))
	_world.step()
	await _runner.simulate_frames(2)
	talk.talk()

	var press := InputEventAction.new()
	press.action = "skill_1"
	press.pressed = true
	talk._unhandled_input(press)

	assert_bool(PlayerSave.load_file(_path).purse.potion).is_true()
	assert_bool((talk.get_node("Buy") as Control).visible).is_false()


func _choose(id: String) -> void:
	var menu: GameMenu = _game.get_node("Menu")
	menu.show_screen(GameMenu.Screen.CHOICE)
	(menu.find_child(id, true, false) as Button).pressed.emit()
	await _runner.simulate_frames(2)


func _enter() -> void:
	await _choose("warrior")
	_town.entered.emit()
	await _runner.simulate_frames(2)


func test_the_gold_of_the_run_shows_once_there_is_some() -> void:
	await _enter()
	var held: Label = _game.get_node("GoldView/Hud/Held")
	assert_bool(held.visible).is_false()

	_world.simulation.gold.held = 5
	await _runner.simulate_frames(2)

	assert_bool(held.visible).is_true()


func test_a_run_left_for_another_class_banks_its_gold_only_once() -> void:
	await _enter()
	_world.simulation.gold.held = 5
	_world.step()
	var menu: GameMenu = _game.get_node("Menu")

	await _choose("archer")
	assert_int(PlayerSave.load_file(_path).purse.gold).is_equal(0)
	menu.kept_run_chosen.emit("warrior")
	await _runner.simulate_frames(2)
	menu.town_chosen.emit()
	await _runner.simulate_frames(2)

	assert_int(PlayerSave.load_file(_path).purse.gold).is_equal(5)


func test_nothing_is_sold_before_a_run_of_a_chosen_seed() -> void:
	await _choose("warrior")
	(_game.get_node("Menu") as GameMenu).seed_chosen.emit(4)
	await _runner.simulate_frames(2)
	var talk: TownTalk = _town.get_node("Talk")
	_world.send(SimCommand.teleport(Outcome.HERO, TownSquare.VILLAGERS[1] + Vector2(-1, 0)))
	_world.step()
	await _runner.simulate_frames(2)

	talk.talk()

	assert_bool((talk.get_node("Offer") as Label).visible).is_false()
	assert_bool((talk.get_node("Buy") as Control).visible).is_false()


func test_the_bought_potion_leaves_the_save_when_the_run_starts() -> void:
	var save := PlayerSave.load_file(_path)
	save.purse.potion = true
	save.save_file(_path)

	await _enter()
	_world.step()

	assert_int(_world.simulation.actor(Outcome.HERO).potions).is_equal(1)
	assert_bool(PlayerSave.load_file(_path).purse.potion).is_false()


func test_a_kept_run_pays_its_gold_before_another_run_replaces_it() -> void:
	await _enter()
	_world.simulation.gold.held = 5
	_world.step()
	var menu: GameMenu = _game.get_node("Menu")

	await _choose("archer")
	await _choose("warrior")
	assert_int(PlayerSave.load_file(_path).purse.gold).is_equal(5)
	await _enter()
	_world.simulation.gold.held = 3
	_world.step()
	await _choose("archer")
	menu.class_chosen.emit("warrior")
	menu.new_dungeon_chosen.emit()
	await _runner.simulate_frames(2)

	assert_int(PlayerSave.load_file(_path).purse.gold).is_equal(8)


func test_a_run_that_is_replaced_from_the_pause_pays_once() -> void:
	await _enter()
	_world.simulation.gold.held = 5
	_world.step()
	(_game.find_child("RunKeeper", true, false) as RunKeeper).keep()

	await _choose("warrior")

	assert_int(PlayerSave.load_file(_path).purse.gold).is_equal(5)
