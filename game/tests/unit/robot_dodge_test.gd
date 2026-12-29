extends GdUnitTestSuite
## The careful robot gets out of what a player sees coming: the lane of a charge, by walking, and by
## a roll when walking is too slow. It also gives up what the game keeps it from reaching (#420).

const HABITS: RobotHabits = preload("res://features/simulate/careful_habits.tres")
const CHARGER: ActorStats = preload("res://features/charger/charger.tres")


## The hero at the start and a charger at `at` that has just aimed at it.
func _charged(at: Vector2) -> Simulation:
	var simulation := Simulation.new(1, Rect2(-20, -20, 40, 40))
	var hero := simulation.actor(simulation.add_actor(DungeonRun.HERO_STATS, Vector2.ZERO))
	var charger := simulation.actor(simulation.add_actor(CHARGER, at))
	PrepareRules.begin(simulation, charger, hero)
	return simulation


## Plays the robot until the run is over. Returns the health lost and the rolls it asked for.
func _played(simulation: Simulation, robot: CarefulRobot) -> Vector2i:
	var hero := simulation.actor(Outcome.HERO)
	var rolls := 0
	for tick in 90:
		var commands := robot.commands(simulation)
		rolls += commands.filter(func(each: SimCommand) -> bool: return each.skill == "dash").size()
		simulation.step(commands)
	return Vector2i(hero.health.maximum - hero.health.current, rolls)


func test_a_charge_is_a_lane_and_not_a_circle() -> void:
	var simulation := _charged(Vector2(0, 5))
	var eyes := RobotEyes.new(HABITS)
	var hero := simulation.actor(Outcome.HERO)
	eyes.look(simulation, hero)
	simulation.tick_count += HABITS.reaction_ticks
	eyes.look(simulation, hero)

	var danger := RobotDanger.new(eyes, HABITS.margin)

	assert_bool(danger.is_safe(Vector2(2, 0))).is_true()
	assert_bool(danger.is_safe(Vector2(0, -2))).is_false()


func test_the_middle_of_a_ring_is_safe() -> void:
	var stats: ActorStats = CHARGER.duplicate()
	stats.attack = AttackStats.new()
	stats.attack.reach = 5.0
	stats.attack.inner_reach = 2.0
	var simulation := Simulation.new(1, Rect2(-20, -20, 40, 40))
	var hero := simulation.actor(simulation.add_actor(DungeonRun.HERO_STATS, Vector2.ZERO))
	var attacker := simulation.actor(simulation.add_actor(stats, Vector2(0, 4)))
	var eyes := RobotEyes.new(HABITS)
	eyes.look(simulation, hero)
	eyes.warning.assign([attacker])

	var danger := RobotDanger.new(eyes, HABITS.margin)

	assert_bool(danger.is_safe(Vector2(0, 3))).is_true()
	assert_bool(danger.is_safe(Vector2.ZERO)).is_false()


func test_it_walks_out_of_the_lane_of_a_charge() -> void:
	var simulation := _charged(Vector2(0, 5))
	var robot := CarefulRobot.new(HABITS)

	assert_vector(Vector2(_played(simulation, robot))).is_equal(Vector2.ZERO)
	assert_float(absf(simulation.actor(Outcome.HERO).position.x)).is_greater(0.5)


func test_it_rolls_when_walking_is_too_slow() -> void:
	var simulation := _charged(Vector2(0, 2))
	var late: RobotHabits = HABITS.duplicate()
	late.reaction_ticks = simulation.actor(2).strike_tick - 1

	var found := _played(simulation, CarefulRobot.new(late))

	assert_int(found.x).is_equal(0)
	assert_int(found.y).is_equal(1)


func test_without_skills_it_never_rolls() -> void:
	var simulation := _charged(Vector2(0, 2))
	var late: RobotHabits = HABITS.duplicate()
	late.reaction_ticks = simulation.actor(2).strike_tick - 1

	assert_int(_played(simulation, WalkingRobot.new(late)).y).is_equal(0)


## The game drops the order for an item that a body stands on, also one the robot cannot see.
func test_it_gives_up_an_item_that_it_cannot_take() -> void:
	var simulation := Simulation.new(1, Rect2(-20, -20, 40, 40))
	simulation.exit_point = Vector2(9, 0)
	simulation.add_actor(DungeonRun.HERO_STATS, Vector2.ZERO)
	Loot.lay(simulation, preload("res://features/loot/rusty_sword.tres"), Vector2(0, 3))
	var robot := CarefulRobot.new(HABITS)
	robot.commands(simulation)
	simulation.tick_count += HABITS.reaction_ticks

	var last: Array[SimCommand] = []
	for tick in CarefulRobot.TRIES + 1:
		last = robot.commands(simulation)

	assert_int(last[0].order).is_equal(SimActor.Order.MOVE)


## A body that it cannot see may stand on its way back: the game then drops the walk.
func test_it_gives_up_a_corridor_that_it_does_not_reach() -> void:
	var rows := PackedStringArray()
	for y in 8:
		rows.append(("......" if y == 3 or y == 4 else "######") + "........")
	var simulation := Simulation.new(1, Rect2(0, 0, 14, 8))
	simulation.floor_map = FloorMap.new(Vector2i.ZERO, rows)
	var hero := simulation.actor(simulation.add_actor(DungeonRun.HERO_STATS, Vector2(4, 4)))
	var retreat := RobotRetreat.new(HABITS)
	retreat.place(simulation, hero, [])
	hero.position = Vector2(8, 4)
	var group: Array[SimActor] = []
	for place: Vector2 in [Vector2(11, 2), Vector2(11, 4), Vector2(11, 6)]:
		group.append(simulation.actor(simulation.add_actor(CHARGER, place)))
	assert_vector(retreat.place(simulation, hero, group)).is_equal(Vector2(4, 4))

	simulation.tick_count += HABITS.hold_ticks

	assert_vector(retreat.place(simulation, hero, group)).is_equal(hero.position)
