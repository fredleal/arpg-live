extends GdUnitTestSuite

const GAME := "res://features/dungeon/dungeon_game.tscn"


func test_the_game_wears_the_look_of_its_floor() -> void:
	var game := _game()
	var view: DungeonLookView = game.get_node("Looks")

	for floor_number in range(1, 4):
		game.call("start", 5, floor_number)

		assert_object(view.look).is_same(DungeonLooks.of(floor_number))


func test_the_name_of_the_place_shows_for_a_moment() -> void:
	var game := _game()
	var world: World = game.get_node("World")
	var title: PlaceName = game.get_node("Hud/Place")

	game.call("start", 5, 2)

	assert_bool(title.visible).is_true()
	assert_str(title.text).is_equal("PLACE_CRYPT")

	world.paused = false
	for tick in PlaceName.TICKS:
		world.step()
	title.advance()

	assert_bool(title.visible).is_false()


func test_repeated_decorations_are_one_object_per_kind() -> void:
	var view: DungeonLookView = _game().get_node("Looks")

	var drawn := view.find_children("*", "GeometryInstance3D", true, false)

	assert_int(drawn.size()).is_equal(view.look.objects.size())


func test_a_look_leaves_the_state_as_it_was() -> void:
	var game := _game()
	var world: World = game.get_node("World")
	var view: DungeonLookView = game.get_node("Looks")
	var before := StateHash.of(world.simulation)

	for look: DungeonLook in DungeonLooks.ALL:
		view.fixed = look
		view.show_look(world.simulation, 1)

	assert_str(StateHash.of(world.simulation)).is_equal(before)


func test_a_decoration_goes_down_with_its_wall() -> void:
	var view: DungeonLookView = _game().get_node("Looks")
	var floor_view: FloorView = view.floor_view
	var banner := _first_on_a_wall(view)

	floor_view.cut([Vector2(floor_view.map().origin + banner.tile) - Vector2(0.1, 0.1)])
	view.refresh()

	assert_bool(view.is_down(banner)).is_true()

	floor_view.cut([])
	view.refresh()
	assert_bool(view.is_down(banner)).is_false()


func _first_on_a_wall(view: DungeonLookView) -> Decoration:
	for each: Decoration in view.placed():
		if each.object.place == LookObject.Place.WALL_FACE:
			return each
	return null


func _game() -> Node3D:
	var game: Node3D = auto_free(load(GAME).instantiate())
	add_child(game)
	return game


func test_a_run_without_a_floor_takes_the_decorations_down() -> void:
	var game := _game()
	var view: DungeonLookView = game.get_node("Looks")
	var world: World = game.get_node("World")

	world.start(Rect2(0, 0, 10, 10))
	view.floor_view.draw(null)
	view.show_look(world.simulation, 1)

	assert_array(view.placed()).is_empty()
