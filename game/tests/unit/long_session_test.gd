extends GdUnitTestSuite
## A long session of the published game: after many dungeons the engine holds no more than after
## the first ones.

const GAME := "res://features/dungeon/dungeon_game.tscn"
const DUNGEONS := 20
## The dungeon that is shown each time something is measured, so that the numbers compare.
const STILL_SEED := 0
## The engine takes about 100 objects once, at some dungeon, and keeps them. This one does it, on
## the third floor, so it is played before the count and no later dungeon is the first.
const FILL_SEED := 18
const FLOORS := 3
const MOST_TICKS := 20000
## The screen is drawn once in this many ticks.
const TICKS_PER_FRAME := 10


func test_twenty_dungeons_leave_nothing_behind(_timeout := 600000) -> void:
	var scene := await _open_game()

	await _play_dungeon(scene, FILL_SEED, FLOORS)

	var rows := await _play(scene, DUNGEONS)

	print(SessionMeter.table(rows))
	assert_array(SessionMeter.grown(rows)).is_empty()


func test_a_leak_made_on_purpose_is_found() -> void:
	var scene := await _open_game()
	var kept: Array[Node] = []
	var leak := func() -> void: kept.append(Node.new())

	var rows := await _play(scene, SessionMeter.WARM_UP + 3, leak)

	assert_array(SessionMeter.grown(rows)).contains(["orphans grew by 2"])
	for each in kept:
		each.free()


func _open_game() -> GdUnitSceneRunner:
	var path := create_temp_dir("long_session") + "/save.json"
	var game: Node = auto_free(load(GAME).instantiate())
	game.save_path = path
	game.shows_title = false
	var scene := scene_runner(game)
	await scene.simulate_frames(2)
	# The test makes the ticks itself.
	(scene.find_child("World") as World).process_mode = Node.PROCESS_MODE_DISABLED
	return scene


## The numbers after each dungeon. `after` is called at the end of each one.
func _play(scene: GdUnitSceneRunner, count: int, after := Callable()) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for index in count:
		await _play_dungeon(scene, index + 1, index % FLOORS + 1)
		if after.is_valid():
			after.call()
		scene.invoke("start", STILL_SEED)
		await scene.simulate_frames(TICKS_PER_FRAME)
		rows.append(SessionMeter.now())
	return rows


## Plays one floor with the robot until the hero dies or leaves it.
func _play_dungeon(scene: GdUnitSceneRunner, seed_value: int, floor_number: int) -> void:
	scene.invoke("start", seed_value, floor_number)
	var world: World = scene.find_child("World")
	var run := world.simulation
	for tick in MOST_TICKS:
		if world.simulation != run or Outcome.of(run, DungeonRobot.HERO) != Outcome.Result.ONGOING:
			return
		for command in DungeonRobot.commands(run):
			world.send(command)
		world.step()
		if tick % TICKS_PER_FRAME == 0:
			await scene.simulate_frames(1)
