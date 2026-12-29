extends GdUnitTestSuite
## What the music of the church asks for: the floor, the drums of a crowd, the boss and the ends.

var _score: ChurchScore


func before_test() -> void:
	_score = ChurchScore.new()


func test_each_floor_has_its_own_piece() -> void:
	for floor_number: int in [1, 2, 3]:
		_score.floor_number = floor_number

		var heard := ChurchScore.WITH_THE_FLOOR.slice(0, 3).map(_score.volume)

		assert_array(heard).contains_exactly(
			[1, 2, 3].map(func(each: int) -> float: return float(each == floor_number))
		)


func test_the_drums_come_with_five_hunters_and_not_with_four() -> void:
	_score.advance(4, false, 0.1)
	assert_float(_score.volume(ChurchScore.Part.DRUMS)).is_zero()

	_score.advance(5, false, 0.1)
	assert_float(_score.volume(ChurchScore.Part.DRUMS)).is_equal(1.0)


func test_the_drums_stay_until_the_fight_is_over() -> void:
	_score.advance(5, false, 0.1)
	_score.advance(1, false, 10.0)
	assert_float(_score.volume(ChurchScore.Part.DRUMS)).is_equal(1.0)

	_score.advance(0, false, ChurchScore.CALM_SECONDS / 2)
	assert_float(_score.volume(ChurchScore.Part.DRUMS)).is_equal(1.0)
	_score.advance(0, false, ChurchScore.CALM_SECONDS)

	assert_float(_score.volume(ChurchScore.Part.DRUMS)).is_zero()


func test_the_boss_has_silence_and_then_its_piece() -> void:
	_score.advance(5, true, 0.1)
	for part: ChurchScore.Part in ChurchScore.Part.values():
		assert_float(_score.volume(part)).is_zero()

	_score.advance(5, true, ChurchScore.SILENCE_SECONDS)

	assert_float(_score.volume(ChurchScore.Part.BOSS)).is_equal(1.0)
	assert_float(_score.volume(ChurchScore.Part.FLOOR_1)).is_zero()
	assert_float(_score.volume(ChurchScore.Part.DRUMS)).is_zero()


func test_leaving_the_boss_brings_the_floor_back_and_a_new_silence() -> void:
	_score.advance(0, true, ChurchScore.SILENCE_SECONDS + 1.0)
	_score.advance(0, false, 0.1)
	assert_float(_score.volume(ChurchScore.Part.FLOOR_1)).is_equal(1.0)

	_score.advance(0, true, 0.1)

	assert_float(_score.volume(ChurchScore.Part.BOSS)).is_zero()


func test_an_end_silences_the_pieces() -> void:
	_score.end = ChurchScore.end_of(Outcome.Result.LOST, false)

	assert_int(_score.end).is_equal(ChurchScore.End.DEATH)
	assert_float(_score.volume(ChurchScore.Part.FLOOR_1)).is_zero()


func test_a_floor_with_another_below_is_not_won() -> void:
	assert_int(ChurchScore.end_of(Outcome.Result.WON, true)).is_equal(ChurchScore.End.NONE)
	assert_int(ChurchScore.end_of(Outcome.Result.WON, false)).is_equal(ChurchScore.End.WIN)
	assert_int(ChurchScore.end_of(Outcome.Result.LOST, true)).is_equal(ChurchScore.End.DEATH)


func test_hunters_are_the_living_enemies_that_are_after_the_hero() -> void:
	var simulation := Simulation.new(1, Rect2(-8, -8, 16, 16))
	var stats := ActorStats.new()
	stats.max_health = 10
	var ids: Array[int] = []
	for at in 4:
		ids.append(simulation.add_actor(stats, Vector2(at, 0)))
	for id: int in ids.slice(1):
		simulation.hunt(id, ids[0])
		simulation.actor(id).memory = SimActor.Memory.SEES
	simulation.actor(ids[2]).memory = SimActor.Memory.NONE
	simulation.actor(ids[3]).health.apply_damage(stats.max_health)

	assert_int(ChurchScore.hunters(simulation, ids[0])).is_equal(1)
