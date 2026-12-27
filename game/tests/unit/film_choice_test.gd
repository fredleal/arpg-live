## Which parts of a run the film shows, and which run it takes (`docs/film.md`).
extends GdUnitTestSuite

const SECOND := Simulation.TICKS_PER_SECOND


func test_cuts_are_in_the_order_of_the_run() -> void:
	var moments := {"exit": Vector2i(3, 90 * SECOND), "group": Vector2i(1, 20 * SECOND)}
	var cuts := [_cut("exit", 5, 0), _cut("group", 2, 3)]

	var found := FilmChoice.windows(cuts, moments)

	(
		assert_array(found)
		. is_equal(
			[
				{"moment": "group", "floor": 1, "from": 18 * SECOND, "to": 23 * SECOND},
				{"moment": "exit", "floor": 3, "from": 85 * SECOND, "to": 90 * SECOND},
			]
		)
	)


func test_a_cut_does_not_show_again_what_the_one_before_showed() -> void:
	var moments := {"boss": Vector2i(3, 50 * SECOND), "exit": Vector2i(3, 53 * SECOND)}
	var cuts := [_cut("boss", 10, 1), _cut("exit", 6, 0)]

	var found := FilmChoice.windows(cuts, moments)

	assert_int(found[1]["from"]).is_equal(51 * SECOND)
	assert_float(FilmChoice.seconds(found)).is_equal(13.0)


func test_a_cut_starts_no_earlier_than_its_floor() -> void:
	var found := FilmChoice.windows([_cut("item", 4, 2)], {"item": Vector2i(2, SECOND)})

	assert_int(found[0]["from"]).is_equal(0)
	assert_int(found[0]["to"]).is_equal(3 * SECOND)


func test_a_run_without_a_moment_has_no_cut_for_it() -> void:
	assert_array(FilmChoice.windows([_cut("item", 4, 2)], {})).is_empty()


func test_the_larger_group_is_the_better_run() -> void:
	assert_bool(FilmChoice.is_better(_run(2, 5, 90), _run(1, 4, 1))).is_true()


func test_of_two_equal_groups_the_closer_win_is_better() -> void:
	assert_bool(FilmChoice.is_better(_run(2, 5, 10), _run(1, 5, 40))).is_true()


func test_of_two_equal_runs_the_lower_seed_stays() -> void:
	assert_bool(FilmChoice.is_better(_run(2, 5, 10), _run(1, 5, 10))).is_false()


func test_any_run_is_better_than_none() -> void:
	assert_bool(FilmChoice.is_better(_run(9, 1, 100), {})).is_true()


func test_the_film_of_the_data_lasts_about_40_seconds() -> void:
	var edit: FilmEdit = load("res://features/film/film.tres")
	var length := 0.0
	for cut: FilmCut in edit.cuts:
		length += cut.before + cut.after

	assert_float(length).is_between(38.0, 45.0)


func _cut(moment: String, before: float, after: float) -> FilmCut:
	var cut := FilmCut.new()
	cut.moment = moment
	cut.before = before
	cut.after = after
	return cut


func _run(seed_value: int, group: int, health: int) -> Dictionary:
	return {"seed": seed_value, "group": group, "health": health}
