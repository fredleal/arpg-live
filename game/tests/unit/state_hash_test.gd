extends GdUnitTestSuite


func test_the_text_lists_the_tick_and_each_actor_in_millimeters() -> void:
	var stats := ActorStats.new()
	stats.max_health = 10
	var simulation := Simulation.new(0, Rect2(-8, -8, 16, 16))
	simulation.add_actor(stats, Vector2(1.2346, -0.5))
	simulation.add_actor(stats, Vector2.ZERO)
	simulation.step()

	var text := StateHash.text(simulation)

	assert_str(text).is_equal("tick 1\nactor 1 1235 -500 10\nactor 2 0 0 10\n")
	assert_str(StateHash.of(simulation)).is_equal(text.sha256_text())


func test_an_exit_adds_its_line_in_millimeters() -> void:
	var simulation := Simulation.new(0, Rect2(-8, -8, 16, 16))
	simulation.exit_point = Vector2(2.5, -1)
	simulation.exit_radius = 0.75

	assert_str(StateHash.text(simulation)).is_equal("tick 0\nexit 2500 -1000 750\n")


func test_the_text_tells_what_a_hunter_remembers_behind_walls() -> void:
	var simulation := _hunt_on_an_open_floor()
	simulation.step()
	var seeing := StateHash.text(simulation)
	var hunter := simulation.actor(1)
	hunter.memory = SimActor.Memory.SEEKS
	var seeking := StateHash.text(simulation)

	assert_str(seeing).ends_with("sees 1 2500 500\n")
	assert_str(seeking).ends_with("seeks 1 2500 500\n")


func _hunt_on_an_open_floor() -> Simulation:
	var stats := ActorStats.new()
	stats.max_health = 10
	stats.detection = 10.0
	stats.attack = AttackStats.new()
	stats.attack.damage = 1
	var simulation := Simulation.new(0, Rect2(0, 0, 3, 1))
	simulation.floor_map = FloorMap.new(Vector2i.ZERO, PackedStringArray(["..."]))
	simulation.add_actor(stats, Vector2(0.5, 0.5))
	simulation.add_actor(stats, Vector2(2.5, 0.5))
	simulation.hunt(1, 2)
	return simulation


func test_arrows_in_the_air_are_part_of_the_text() -> void:
	var simulation := _hunt_on_an_open_floor()
	var shot := simulation.actor(1).stats.attack
	shot.reach = 5.0
	shot.arrow_speed = 6.0
	shot.cooldown_ticks = 60
	simulation.actor(1).last_attack_tick = -shot.cooldown_ticks
	simulation.step()
	simulation.step()

	assert_str(StateHash.text(simulation)).ends_with("arrow 1 600 500 5500 500\n")
