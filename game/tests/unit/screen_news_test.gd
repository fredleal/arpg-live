extends GdUnitTestSuite
## What the computer layout says while the list of worn items and the old readouts are away.

const GAME: PackedScene = preload("res://features/dungeon/dungeon_game.tscn")
const SAVE := "user://screen_news_test.json"


func before_test() -> void:
	DirAccess.remove_absolute(SAVE)


func test_low_health_darkens_the_edge_of_the_screen() -> void:
	var game := await _game()
	var edge: LowHealthEdge = game.get_node("ScreenLayout/Edge")
	var health: Health = (game.get_node("HeroOrders") as HeroOrders).hero().health

	health.apply_damage(health.maximum / 2)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(edge.low).is_false()

	health.apply_damage(health.maximum * 3 / 10)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(edge.low).is_true()


func test_a_line_says_what_was_picked_up() -> void:
	var game := await _game()
	var world: World = game.get_node("World")
	var hero := (game.get_node("HeroOrders") as HeroOrders).hero()
	var coat: Item = load("res://features/loot/padded_coat.tres")

	Loot.lay(world.simulation, coat, hero.position)
	world.step()

	var line: Label = game.get_node("SaveNotice/Box/Panel/Text")
	assert_str(line.text).contains(tr(coat.title))


func _game() -> Node:
	var game := GAME.instantiate()
	game.shows_title = false
	game.save_path = SAVE
	add_child(auto_free(game))
	await get_tree().process_frame
	await get_tree().process_frame
	return game
