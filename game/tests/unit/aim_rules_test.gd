extends GdUnitTestSuite
## Where an aim goes (`AimRules`): the group near the direction, or else the nearest one.

const FAR := 8.0
const WIDE := 2.0


func test_without_a_direction_it_takes_the_centre_of_the_nearest_group() -> void:
	var run := _run([Vector2(3, 0), Vector2(3, 1), Vector2(-5, 0)])

	var at := AimRules.point(run, run.actor(1), Vector2.ZERO, FAR, WIDE)

	assert_vector(at).is_equal_approx(Vector2(3, 0.5), Vector2.ONE * 0.01)


func test_a_direction_takes_the_group_on_that_side_even_when_it_is_further() -> void:
	var run := _run([Vector2(3, 0), Vector2(-5, 0), Vector2(-5, 1)])

	var at := AimRules.point(run, run.actor(1), Vector2.LEFT, FAR, WIDE)

	assert_vector(at).is_equal_approx(Vector2(-5, 0.5), Vector2.ONE * 0.01)


func test_with_nothing_on_that_side_or_in_reach_there_is_no_point() -> void:
	var run := _run([Vector2(3, 0), Vector2(20, 20)])

	assert_vector(AimRules.point(run, run.actor(1), Vector2.UP, FAR, WIDE)).is_equal(Vector2.INF)
	assert_vector(AimRules.point(run, run.actor(1), Vector2.ZERO, 1.0, WIDE)).is_equal(Vector2.INF)


## The line of the sword's charged attack is narrower than a group can be.
func test_a_line_at_two_enemies_apart_hits_one_of_them() -> void:
	var run := _run([Vector2(3, -0.9), Vector2(3, 0.9)])
	var hero := run.actor(1)
	var stats: ActorStats = hero.stats.duplicate()
	(load("res://features/weapons/sword.tres") as Weapon).arm(stats)
	hero.stats = stats

	var way := AimRules.line(run, hero, Vector2.ZERO, WIDE)

	assert_array(HeavyRules.reached(run, hero, way)).is_not_empty()


## The bolt of the mage has no width: through the middle of two it would fly between them. Rounding
## decides what a line without width touches, so it is asked at many places.
func test_a_bolt_is_aimed_at_an_enemy_of_the_group_and_not_between_two() -> void:
	for step in 20:
		var off := 0.5 + step * 0.02
		var run := _run([Vector2(4, -off), Vector2(4, off)])
		var hero := run.actor(1)
		var stats: ActorStats = hero.stats.duplicate()
		(load("res://features/mage/mage_staff.tres") as Weapon).arm(stats)
		hero.stats = stats

		var way := AimRules.line(run, hero, Vector2.ZERO, WIDE)

		var at_them := [hero.position.direction_to(run.actor(2).position)]
		at_them.append(hero.position.direction_to(run.actor(3).position))
		assert_array(at_them).contains([way])


func test_a_middle_inside_a_wall_gives_way_to_an_enemy() -> void:
	var run := _run([Vector2(4.5, -0.5), Vector2(4.5, 1.5)])
	run.actor(1).position = Vector2(0.5, 0.5)
	var rows := PackedStringArray()
	for y in range(-8, 8):
		rows.append(".".repeat(12) + ("#" if y == 0 else ".") + ".".repeat(3))
	run.floor_map = FloorMap.new(Vector2i(-8, -8), rows)

	var at := AimRules.point(run, run.actor(1), Vector2.ZERO, FAR, 2.5)

	var enemies := [run.actor(2).position, run.actor(3).position]
	assert_array(enemies).contains([at])


## A hero at the middle and an enemy at each place.
func _run(places: Array) -> Simulation:
	var run := Simulation.new(1, Rect2(-30, -30, 60, 60))
	run.add_actor(load("res://features/hero/hero.tres"), Vector2.ZERO)
	for place: Vector2 in places:
		run.add_actor(load("res://features/enemy/enemy.tres"), place)
	return run
