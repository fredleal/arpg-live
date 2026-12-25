extends GdUnitTestSuite

## The events and errors around a copied situation.

const HERO: ActorStats = preload("res://features/hero/hero.tres")


func test_an_error_right_after_opening_has_the_tick_of_the_situation() -> void:
	var world := _walk(60)
	var text := Situation.write(world.recording(), world.simulation, {})
	var check := DataCheck.new()
	var opened: World = auto_free(World.new())

	assert_array(opened.open(Situation.read(text, check)["recording"])).is_empty()
	opened.history.add_error("error", "broke")

	assert_array(opened.history.errors()).contains_exactly(["tick 60: error: broke"])


func test_a_recording_over_the_limit_alone_keeps_the_events_and_errors() -> void:
	var world := _walk(10)
	var recording := world.recording()
	var rng := Rng.new(2)
	# Numbers that gzip cannot make small.
	for tick in 8000:
		var to := Vector2(rng.range_float(-7, 7), rng.range_float(-7, 7))
		Recording.add_command(recording, tick + 1, SimCommand.move(1, to))
	var lines := {"events": ["tick 3: actor 2 died"], "errors": ["tick 4: error: broke"]}

	var text := Situation.write(recording, world.simulation, lines)

	var told := JSON.parse_string(text)["situation"] as Dictionary
	assert_int(text.length()).is_greater(Situation.ISSUE_LIMIT)
	assert_array(told["events"]).is_equal(lines["events"])
	assert_array(told["errors"]).is_equal(lines["errors"])


## A recorded run of a hero alone.
func _walk(ticks: int) -> World:
	var world: World = auto_free(World.new())
	world.start(Rect2(-8, -8, 16, 16))
	world.simulation.add_actor(HERO, Vector2.ZERO)
	world.record()
	world.send(SimCommand.move(1, Vector2(3, 3)))
	for tick in ticks:
		world.step()
	return world
