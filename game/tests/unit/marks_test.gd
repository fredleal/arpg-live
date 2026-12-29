extends GdUnitTestSuite
## The marks test room: the walking robot loses it, the gathering one wins it, its numbers survive
## a recording, and the scene opens.

const TABLE := preload("res://features/simulate/marks_table.gd")


func test_a_robot_that_only_walks_loses() -> void:
	var simulation: Simulation = TABLE.play(MarksRobot.Style.WALK, 1)
	assert_int(Outcome.of(simulation, Outcome.HERO)).is_equal(Outcome.Result.LOST)


func test_a_robot_that_gathers_and_bursts_wins() -> void:
	var simulation: Simulation = TABLE.play(MarksRobot.Style.GATHER, 1)
	assert_int(Outcome.of(simulation, Outcome.HERO)).is_equal(Outcome.Result.WON)


func test_a_recording_of_the_room_keeps_the_marks() -> void:
	var simulation := Simulation.new(3, MarksRoom.bounds())
	MarksRoom.set_up(simulation)
	var data := Recording.of_start(simulation)
	data["ticks"] = 0
	var check := DataCheck.new()
	var run := Recording.read(data, check)
	assert_array(check.errors).is_empty()
	assert_int(run.simulation.marks.table.damage_per_mark).is_equal(MarksRoom.RULES.damage_per_mark)


func test_the_scene_opens_with_the_warrior_in_the_shut_room() -> void:
	var runner := scene_runner("res://tests/scenes/marks.tscn")
	var world: World = runner.find_child("World")
	world.step()
	assert_int(world.simulation.waves.arenas[0].stage).is_equal(Arena.Stage.SHUT)
	assert_int(world.simulation.actor(Outcome.HERO).stats.skills.size()).is_equal(2)
