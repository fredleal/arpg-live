extends GdUnitTestSuite

const HERO: ActorStats = preload("res://features/hero/hero.tres")
const ENEMY: ActorStats = preload("res://features/enemy/enemy.tres")


func test_a_recorded_game_plays_back_to_the_same_state() -> void:
	var world := _live_game()
	var data := world.recording()
	var played: World = auto_free(World.new())

	assert_array(played.play(data)).is_empty()
	for tick: int in data["ticks"]:
		played.step()

	assert_str(StateHash.text(played.simulation)).is_equal(StateHash.text(world.simulation))


func test_playback_ignores_live_input() -> void:
	var data := _live_game().recording()
	var played: World = auto_free(World.new())
	played.play(data)

	played.send(SimCommand.move(1, Vector2(-5, -5)))
	for tick: int in data["ticks"]:
		played.step()

	assert_str(StateHash.of(played.simulation)).is_equal(
		StateHash.of(Recording.replay(data, DataCheck.new()))
	)


func test_playback_stops_where_the_recording_ends() -> void:
	var world := _live_game()
	var played: World = auto_free(World.new())
	played.play(world.recording())

	for tick: int in world.simulation.tick_count + 30:
		played.step()

	assert_str(StateHash.text(played.simulation)).is_equal(StateHash.text(world.simulation))


func test_a_saved_game_replays_to_the_same_state() -> void:
	var world := _live_game()
	var path := create_temp_dir("recording").path_join("live.json")
	Recording.save_file(path, world.recording())

	var replayed := Recording.replay(Recording.load_file(path), DataCheck.new())

	assert_str(StateHash.text(replayed)).is_equal(StateHash.text(world.simulation))


func test_a_new_start_ends_the_playback() -> void:
	var world: World = auto_free(World.new())
	world.play(_live_game().recording())

	world.start(Rect2(-8, -8, 16, 16))
	var id := world.simulation.add_actor(HERO, Vector2.ZERO)
	world.send(SimCommand.move(id, Vector2(1, 0)))
	world.step()

	assert_float(world.simulation.actor(id).position.x).is_greater(0.0)


func test_recording_cannot_start_in_the_middle_of_a_run() -> void:
	var world: World = auto_free(World.new())
	world.step()

	assert_bool(world.record()).is_false()
	assert_dict(world.recording()).is_empty()


## A hero that walks and attacks, and an enemy that hunts them.
func _live_game() -> World:
	var world: World = auto_free(World.new())
	world.start(Rect2(-8, -8, 16, 16), 7)
	var hero := world.simulation.add_actor(HERO, Vector2.ZERO)
	var enemy := world.simulation.add_actor(ENEMY, Vector2(4, 1.3))
	world.simulation.hunt(enemy, hero)
	assert_bool(world.record()).is_true()
	for tick in 90:
		if tick == 10:
			world.send(SimCommand.move(hero, Vector2(1.7, -0.3)))
		if tick == 50:
			world.send(SimCommand.attack(hero, enemy))
		world.step()
	return world
