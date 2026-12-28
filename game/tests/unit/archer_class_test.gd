extends GdUnitTestSuite
## The archer as a class: its numbers, and how it fights a crowd when a robot plays it.

const SEEDS := 5


func test_the_archer_has_medium_health_a_bow_and_four_skills() -> void:
	var archer := HeroClasses.in_query("?class=archer")

	var stats := archer.armed_stats()

	assert_str(archer.id()).is_equal("archer")
	assert_int(stats.max_health).is_between(61, 99)
	assert_str(archer.weapon.title).is_equal("WEAPON_BOW")
	assert_float(stats.attack.arrow_speed).is_greater(0.0)
	assert_int(stats.attack.walk_percent).is_greater(0)
	assert_int(stats.heavy.pierce).is_equal(-1)
	(
		assert_array(
			stats.skills.map(func(each: CommandAbility) -> int: return each.kills_to_fill())
		)
		. contains_exactly([0, 0, 0, 25])
	)


func test_the_bow_shoots_while_the_archer_walks() -> void:
	var trial := AreaTrial.new(HeroClasses.named("archer"), _nothing, 1)
	var hero := trial.simulation.actor(1)
	trial.simulation.add_actor(AreaTrial.ENEMY, hero.position + Vector2(5, 0))
	var from := hero.position

	trial.simulation.step([SimCommand.move(1, from + Vector2(0, 5))])

	assert_int(trial.simulation.arrows.size()).is_equal(1)
	assert_vector(hero.position).is_not_equal(from)


func test_a_robot_reaches_groups_and_hardly_stands_still() -> void:
	var reached := 0.0
	var standing := 0.0
	for seed_value in SEEDS:
		var trial := _fight("archer", ArcherRobot.commands, seed_value)
		reached += trial.average_reached() / SEEDS
		standing += trial.standing_share() / SEEDS

		assert_int(trial.casts.size()).is_greater(2)
	assert_float(reached).is_greater_equal(3.0)
	assert_float(standing).is_less(0.2)


func test_the_table_of_the_robot_beside_the_warrior() -> void:
	for each: Array in [["archer", ArcherRobot.commands], ["warrior", DungeonRobot.commands]]:
		var trial := _fight(each[0], each[1], 1)
		var values := [each[0], trial.average_reached(), trial.standing_share() * 100.0]
		values += [
			trial.ticks / Simulation.TICKS_PER_SECOND, trial.simulation.actor(1).health.current
		]
		print("%s: %.1f per area hit, %.0f%% still, %d s, %d health" % values)
		print("  " + "\n  ".join(trial.lines()))

		assert_int(trial.ticks).is_greater(0)


func _fight(name: String, robot: Callable, seed_value: int) -> AreaTrial:
	var trial := AreaTrial.new(HeroClasses.named(name), robot, seed_value)
	trial.run()
	return trial


func _nothing(_simulation: Simulation) -> Array[SimCommand]:
	return []


func test_a_rain_with_nobody_to_fall_on_keeps_its_charge() -> void:
	var trial := AreaTrial.new(HeroClasses.named("archer"), _nothing, 1)
	var hero := trial.simulation.actor(1)
	hero.filled = 25

	trial.simulation.step([SimCommand.skill_at(1, 4)])

	assert_int(hero.filled).is_equal(25)
	(
		assert_array(
			trial.simulation.ignored.map(func(each: Dictionary) -> String: return each.reason)
		)
		. contains_exactly([CommandRules.NO_AIM])
	)


func test_a_trap_with_nobody_to_catch_keeps_its_wait() -> void:
	var trial := AreaTrial.new(HeroClasses.named("archer"), _nothing, 1)

	trial.simulation.step([SimCommand.skill_at(1, 1)])

	assert_bool(trial.simulation.actor(1).ready_at.has("snare")).is_false()
	assert_str(trial.simulation.ignored[0].reason).is_equal(CommandRules.NO_AIM)


func test_a_parry_stops_an_arrow_that_goes_through_all() -> void:
	var trial := AreaTrial.new(HeroClasses.named("archer"), _nothing, 1)
	var simulation := trial.simulation
	var hero := simulation.actor(1)
	var guard := HeroClasses.named("warrior").armed_stats()
	guard.side = 2
	hero.stats.side = 1
	for meters: float in [3.0, 5.0]:
		simulation.add_actor(guard, hero.position + Vector2(meters, 0))
	simulation.step([SimCommand.skill_at(2, 3, hero.position)])

	var all: Array[Vector2] = [Vector2.RIGHT]
	ArrowRules.shoot(simulation, hero, hero.stats.heavy, all)
	for tick in 30:
		simulation.step()

	for id: int in [2, 3]:
		assert_int(simulation.actor(id).health.current).is_equal(guard.max_health)


func test_the_marks_of_a_run_are_gone_in_the_next() -> void:
	var world: World = auto_free(World.new())
	world.start(Rect2(0, 0, 20, 20), 1)
	world.simulation.add_actor(HeroClasses.named("archer").armed_stats(), Vector2(10, 10))
	var marks: ArcherMarks = auto_free(ArcherMarks.new())
	add_child(world)
	add_child(marks)
	marks.world = world
	world.send(SimCommand.skill_at(1, 1))
	world.step()
	marks.show_events(world.simulation.events)

	marks.clear()
	world.start(Rect2(0, 0, 20, 20), 1)
	marks.refresh()

	var shown := marks.get_children().filter(
		func(each: MeshInstance3D) -> bool:
			return each.visible and not each.is_queued_for_deletion()
	)
	assert_array(shown).is_empty()


func test_a_leap_with_no_enemy_goes_the_way_the_archer_walks() -> void:
	var trial := AreaTrial.new(HeroClasses.named("archer"), _nothing, 1)
	var hero := trial.simulation.actor(1)
	var from := hero.position
	trial.simulation.step([SimCommand.move(1, from + Vector2(0, 8))])

	trial.simulation.step([SimCommand.skill_at(1, 3)])
	for tick in 30:
		trial.simulation.step()

	assert_float(hero.position.y).is_greater(from.y + 4.0)


func test_the_checks_see_a_dash_that_ends_on_a_body() -> void:
	var trial := AreaTrial.new(HeroClasses.named("archer"), _nothing, 1)
	var simulation := trial.simulation
	var hero := simulation.actor(1)
	var other := simulation.actor(simulation.add_actor(AreaTrial.ENEMY, Vector2(2, 2)))
	var positions: Dictionary[int, Vector2] = {1: hero.position, other.id: other.position}
	hero.dash = Dash.new()
	hero.position = other.position
	var charges := ChargeCheck.new(simulation)

	hero.dash.end = simulation.tick_count + 1
	assert_int(BodyCheck.overlapping(simulation, positions, charges)).is_equal(0)
	hero.dash.end = simulation.tick_count
	assert_int(BodyCheck.overlapping(simulation, positions, charges)).is_equal(1)


func test_the_run_log_names_each_skill() -> void:
	var history := RunLog.new()
	var kinds := [SimEvent.Kind.SNARE, SimEvent.Kind.VOLLEY, SimEvent.Kind.LEAP]
	var events: Array[SimEvent] = []
	for kind: SimEvent.Kind in kinds + [SimEvent.Kind.RAIN]:
		events.append(SimEvent.new(kind, 1))

	history.add_tick(1, events, [])

	assert_str("\n".join(history.events())).not_contains("hit actor")


func test_the_body_faces_where_a_leap_shoots() -> void:
	var world: World = auto_free(World.new())
	add_child(world)
	world.start(Rect2(0, 0, 20, 20), 1)
	world.paused = true
	var archer := HeroClasses.named("archer").armed_stats()
	world.simulation.add_actor(archer, Vector2(10, 10))
	world.simulation.add_actor(AreaTrial.ENEMY, Vector2(13, 10))
	var drawn: Hero = auto_free(load("res://features/hero/hero.tscn").instantiate())
	add_child(drawn)
	drawn.follow(world, 1)

	world.send(SimCommand.skill_at(1, 3))
	world.step()
	drawn.refresh()

	assert_float(world.simulation.actor(1).dash.way.x).is_less(0.0)
	assert_vector(drawn.looks()).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.01)
