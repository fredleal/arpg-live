extends GdUnitTestSuite
## The layout for touch: what it shows, the flick on the attack button, the stick and the square.

const GAME: PackedScene = preload("res://features/dungeon/dungeon_game.tscn")
const SAVE := "user://touch_layout_test.json"
const GONE: PackedStringArray = [
	"FightSounds/Buttons/Sound", "Hud/Shake", "Hud/Seed", "Hud/HeroHealth", "LootView/Hud/Panel"
]
const ROUND: PackedStringArray = [
	"Skills/Skill1", "Skills/Skill2", "Skills/Skill3", "Skills/Skill4", "Dash/Layer/Button"
]


func before_test() -> void:
	DirAccess.remove_absolute(SAVE)


func after_test() -> void:
	ScreenLayout.choice = ""


func test_only_what_a_fight_needs_is_shown_with_health_on_top() -> void:
	var game := await _game()

	for path: String in GONE:
		var gone: Control = game.get_node(path)
		assert_bool(gone.is_visible_in_tree()).override_failure_message(path).is_false()
	var health: Control = game.get_node("ScreenLayout/Health")
	assert_bool(health.visible).is_true()
	assert_float(health.position.y).is_less(100.0)
	var floor_name: Control = game.get_node("Hud/Floor")
	assert_float(floor_name.position.y).is_greater(health.position.y)


func test_all_round_buttons_have_one_size_and_no_letters() -> void:
	var game := await _game()

	for path: String in ROUND:
		var button: SkillButton = game.get_node(path)
		assert_vector(button.size).override_failure_message(path).is_equal(Vector2(92, 92))
		assert_bool(button.touch).is_true()
	assert_vector((game.get_node("Attack/Button") as Control).size).is_equal(Vector2(156, 156))


func test_only_a_quick_long_drag_is_a_flick() -> void:
	assert_bool(TouchMoves.is_flick(Vector2(-TouchMoves.SWIPE, 0), 100)).is_true()
	assert_bool(TouchMoves.is_flick(Vector2(-TouchMoves.DEAD, 0), 100)).is_false()
	assert_bool(TouchMoves.is_flick(Vector2(-200, 0), TouchMoves.SWIPE_MSEC + 1)).is_false()


func test_a_flick_that_starts_on_the_attack_button_rolls() -> void:
	var game := await _game()
	var attack: SkillButton = game.get_node("Attack/Button")
	var orders: HeroOrders = game.get_node("HeroOrders")
	var before := orders.hero().position

	attack.pressed.emit()
	attack.let_go.emit(Vector2(-120, 0))
	for tick in 20:
		await get_tree().physics_frame

	assert_float(orders.hero().position.distance_to(before)).is_greater(1.0)


func test_a_stick_shows_only_under_a_thumb_on_the_left() -> void:
	var game := await _game()
	var stick: TouchStick = game.get_node("ScreenLayout/Stick")
	assert_bool(stick.visible).is_false()

	_touch(game, Vector2(100, 1000), true)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(stick.visible).is_true()
	_touch(game, Vector2(100, 1000), false)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(stick.visible).is_false()


func test_in_the_square_talk_takes_the_place_of_attack() -> void:
	var game := await _game()
	var place := (game.get_node("Attack/Button") as Control).position

	game._go_to_town()
	await get_tree().process_frame
	await get_tree().process_frame

	assert_vector((game.get_node("Town/Talk/Button") as Control).position).is_equal(place)


func test_nothing_of_the_square_and_the_gold_overlaps() -> void:
	var paths := ["Town/Talk/Button", "Town/Talk/Buy", "GoldView/Hud/Held", "Hud/Floor"]
	paths += ["ScreenLayout/Health", "ScreenLayout/PickupLine/Line"]
	for units: Vector2i in [Vector2i(720, 1558), Vector2i(1558, 720)]:
		var game := await _game(units)
		var areas: Array[Rect2] = []
		for path: String in paths:
			areas.append((game.get_node(path) as Control).get_global_rect())
		assert_float(areas[1].position.x).is_equal(areas[0].position.x)
		for index in areas.size():
			var inside := Rect2(Vector2.ZERO, units).encloses(areas[index])
			assert_bool(inside).override_failure_message("%s" % areas[index]).is_true()
			for other in index:
				var message := "%s: %s and %s" % [units, paths[index], paths[other]]
				var hits := areas[index].intersects(areas[other])
				assert_bool(hits).override_failure_message(message).is_false()


func _touch(game: Node, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = down
	game.get_viewport().push_input(touch)


## A phone upright.
func _game(units := Vector2i(720, 1558)) -> Node:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = units
	add_child(viewport)
	ScreenLayout.choice = "touch"
	var options := GameOptions.new()
	options.screen = "touch"
	options.keep(SAVE)
	var game := GAME.instantiate()
	game.shows_title = false
	game.save_path = SAVE
	viewport.add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	return game


func test_a_number_that_a_hint_names_is_drawn_on_touch_and_a_letter_is_not() -> void:
	var button: SkillButton = auto_free(SkillButton.new())
	button.touch = true

	button.key = "3"
	assert_str(button.shown_key()).is_equal("3")
	button.key = "Q"
	assert_str(button.shown_key()).is_empty()


func test_the_stick_is_under_the_thumb_that_walks() -> void:
	var game := await _game()
	var moves: TouchMoves = game.get_node("TouchMoves")
	_touch(game, Vector2(100, 1000), true)
	var second := InputEventScreenTouch.new()
	second.index = 1
	second.position = Vector2(200, 1200)
	second.pressed = true
	game.get_viewport().push_input(second)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(200, 1100)
	game.get_viewport().push_input(drag)

	assert_vector(moves.thumbs()[0].from).is_equal(Vector2(200, 1200))
	moves.release()
