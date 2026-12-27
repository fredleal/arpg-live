extends GdUnitTestSuite

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const HABITS: RobotHabits = preload("res://features/simulate/careful_habits.tres")
const BRUTE: ActorStats = preload("res://features/brute/brute.tres")
const SWORD: Item = preload("res://features/loot/rusty_sword.tres")
const EXIT := Vector2(9, 0)
const POTION: Item = preload("res://features/potion/healing_potion.tres")


func _room() -> Simulation:
	var simulation := Simulation.new(1, Rect2(-10, -10, 20, 20))
	simulation.exit_point = EXIT
	simulation.exit_radius = 1.0
	simulation.add_actor(DungeonRun.HERO_STATS, Vector2.ZERO)
	return simulation


## What the robot orders once it has had the time to react.
func _after_reaction(robot: CarefulRobot, simulation: Simulation) -> Array[SimCommand]:
	robot.commands(simulation)
	simulation.tick_count += HABITS.reaction_ticks
	return robot.commands(simulation)


func test_it_drinks_a_potion_when_badly_hurt() -> void:
	var simulation := _room()
	Potions.take(simulation.actor(1), POTION)
	simulation.actor(1).health.apply_damage(simulation.actor(1).health.maximum - 1)

	var commands := CarefulRobot.new(HABITS).commands(simulation)

	assert_int(commands[-1].kind).is_equal(SimCommand.Kind.DRINK)


func test_it_leaves_a_potion_it_has_no_room_for() -> void:
	var simulation := _room()
	for index in POTION.carry:
		Potions.take(simulation.actor(1), POTION)
	Loot.lay(simulation, POTION, Vector2(0, 3))

	var commands := _after_reaction(CarefulRobot.new(HABITS), simulation)

	assert_int(commands[0].order).is_equal(SimActor.Order.MOVE)
	assert_vector(commands[0].point).is_equal(EXIT)


func test_it_does_nothing_about_an_enemy_before_it_could_react() -> void:
	var simulation := _room()
	simulation.add_actor(RULES.enemy, Vector2(0, 3))

	var commands := CarefulRobot.new(HABITS).commands(simulation)

	assert_int(commands[0].order).is_equal(SimActor.Order.MOVE)
	assert_vector(commands[0].point).is_equal(EXIT)


func test_it_attacks_the_nearest_enemy_it_has_noticed() -> void:
	var simulation := _room()
	simulation.add_actor(RULES.enemy, Vector2(0, 5))
	var near := simulation.add_actor(RULES.enemy, Vector2(0, -3))

	var commands := _after_reaction(CarefulRobot.new(HABITS), simulation)

	assert_int(commands[0].order).is_equal(SimActor.Order.ATTACK)
	assert_int(commands[0].target).is_equal(near)


func test_it_leaves_the_area_of_a_warning() -> void:
	var simulation := _room()
	var brute := simulation.actor(simulation.add_actor(BRUTE, Vector2(0, 1.5)))
	PrepareRules.begin(simulation, brute, simulation.actor(1))

	var commands := _after_reaction(CarefulRobot.new(HABITS), simulation)

	assert_int(commands[0].order).is_equal(SimActor.Order.MOVE)
	assert_float(commands[0].point.distance_to(brute.position)).is_greater(BRUTE.attack.reach)


func test_it_steps_aside_from_an_arrow() -> void:
	var simulation := _room()
	var shot := AttackStats.new()
	shot.arrow_speed = 10.0
	simulation.arrows.append(Arrow.new(9, shot, Vector2(-5, 0), Vector2(5, 0)))

	var commands := _after_reaction(CarefulRobot.new(HABITS), simulation)

	assert_float(absf(commands[0].point.y)).is_greater(ArrowRules.HIT_RADIUS)


func test_it_takes_a_better_item_and_leaves_an_equal_one() -> void:
	var simulation := _room()
	Loot.lay(simulation, SWORD, Vector2(0, 3))

	var commands := _after_reaction(CarefulRobot.new(HABITS), simulation)
	assert_int(commands[0].order).is_equal(SimActor.Order.TAKE)

	simulation.actor(1).wear(SWORD)
	commands = _after_reaction(CarefulRobot.new(HABITS), simulation)
	assert_int(commands[0].order).is_equal(SimActor.Order.MOVE)


## A room 8 m wide, with a corridor 2 m wide to its left.
func _with_corridor() -> Simulation:
	var rows := PackedStringArray()
	for y in 8:
		var corridor := "......" if y == 3 or y == 4 else "######"
		rows.append(corridor + "........")
	var simulation := Simulation.new(1, Rect2(0, 0, 14, 8))
	simulation.floor_map = FloorMap.new(Vector2i.ZERO, rows)
	simulation.exit_point = Vector2(13, 4)
	simulation.exit_radius = 1.0
	simulation.add_actor(DungeonRun.HERO_STATS, Vector2(4, 4))
	return simulation


func test_it_goes_back_to_the_corridor_from_a_group() -> void:
	var simulation := _with_corridor()
	var robot := CarefulRobot.new(HABITS)
	robot.commands(simulation)
	simulation.actor(1).position = Vector2(8, 4)
	for place: Vector2 in [Vector2(11, 2), Vector2(11, 4), Vector2(11, 6)]:
		simulation.add_actor(RULES.enemy, place)

	var commands := _after_reaction(robot, simulation)

	assert_int(commands[0].order).is_equal(SimActor.Order.MOVE)
	assert_vector(commands[0].point).is_equal(Vector2(4, 4))


func test_it_does_not_know_of_what_is_behind_a_wall() -> void:
	var simulation := _with_corridor()
	simulation.actor(1).position = Vector2(2, 4)
	simulation.add_actor(RULES.enemy, Vector2(8, 1))

	var commands := _after_reaction(CarefulRobot.new(HABITS), simulation)

	assert_vector(commands[0].point).is_equal(simulation.exit_point)


func test_a_dungeon_is_played_the_same_way_each_time() -> void:
	var first := DungeonPlay.careful(1).play()

	assert_dict(DungeonPlay.careful(1).play()).is_equal(first)
	assert_dict(first["failure"]).is_empty()


func test_it_remembers_a_warning_when_a_wall_hides_the_attacker() -> void:
	var simulation := _with_corridor()
	var brute := simulation.actor(simulation.add_actor(BRUTE, Vector2(6.5, 2)))
	var robot := CarefulRobot.new(HABITS)
	simulation.actor(1).position = Vector2(6.5, 6)
	PrepareRules.begin(simulation, brute, simulation.actor(1))
	_after_reaction(robot, simulation)
	simulation.actor(1).position = Vector2(5, 3.5)
	assert_bool(simulation.sees(Vector2(5, 3.5), brute.position)).is_false()

	var commands := robot.commands(simulation)

	assert_vector(commands[0].point).is_not_equal(simulation.exit_point)
	assert_float(commands[0].point.distance_to(brute.position)).is_greater(BRUTE.attack.reach)


func test_it_waits_rather_than_walk_into_a_warning() -> void:
	var simulation := _room()
	var brute := simulation.actor(simulation.add_actor(BRUTE, Vector2(2.6, 0)))
	PrepareRules.begin(simulation, brute, simulation.actor(1))
	var robot := CarefulRobot.new(HABITS)

	var commands := _after_reaction(robot, simulation)

	assert_array(commands).is_empty()


func test_it_does_not_flee_from_a_heal() -> void:
	var simulation := _room()
	var healer := simulation.actor(simulation.add_actor(RULES.healer, Vector2(3, 0)))
	var friend := simulation.actor(simulation.add_actor(RULES.enemy, Vector2(3, 1)))
	healer.attack = healer.stats.heal
	PrepareRules.begin(simulation, healer, friend)

	var commands := _after_reaction(CarefulRobot.new(HABITS), simulation)

	assert_int(commands[0].order).is_equal(SimActor.Order.ATTACK)


func test_it_takes_the_reaction_time_again_for_what_went_out_of_view() -> void:
	var simulation := _room()
	var enemy := simulation.actor(simulation.add_actor(RULES.enemy, Vector2(0, 3)))
	var robot := CarefulRobot.new(HABITS)
	_after_reaction(robot, simulation)
	enemy.position = Vector2(-9, -9)
	robot.commands(simulation)
	enemy.position = Vector2(0, 3)

	var commands := robot.commands(simulation)

	assert_int(commands[0].order).is_equal(SimActor.Order.MOVE)
