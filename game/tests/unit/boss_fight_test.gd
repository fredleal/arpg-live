extends GdUnitTestSuite
## The robots against the boss: each attacks it, and steps out of only some of its warnings, so that
## some fights are won and some are lost.

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const BOSS_STATS: ActorStats = preload("res://features/boss/boss.tres")
const ROOM := Rect2(-7.2, -7.2, 14.4, 14.4)
const FIGHTS := 200
const LIMIT := 180 * Simulation.TICKS_PER_SECOND


func test_the_robots_win_some_fights_and_lose_some() -> void:
	var results: Dictionary[Outcome.Result, int] = {}
	for seed_value in FIGHTS:
		var result := _fight(seed_value)
		results[result] = results.get(result, 0) + 1
	var won: int = results.get(Outcome.Result.WON, 0)
	var lost: int = results.get(Outcome.Result.LOST, 0)
	print("boss fights of %d: %d won, %d lost" % [FIGHTS, won, lost])

	assert_int(won).is_greater(0)
	assert_int(lost).is_greater(0)


func _fight(seed_value: int) -> Outcome.Result:
	var robot := Rng.new(seed_value)
	var simulation := Simulation.new(seed_value, ROOM)
	# As tough as a hero that got to the boss with its items: the fight is long.
	var tough: ActorStats = HERO_STATS.duplicate()
	tough.max_health = HERO_STATS.max_health * 3
	var hero := simulation.add_actor(tough, Vector2(-4, 4))
	var boss := simulation.add_actor(BOSS_STATS, Vector2(2, -2))
	simulation.hunt(boss, hero)
	simulation.keep_in(boss, ROOM)
	# How careful this robot is: the chance that it reacts to a warning.
	var careful := robot.range_float(0.0, 1.0)
	var back_at := 0
	var commands: Array[SimCommand] = [SimCommand.attack(hero, boss)]
	while Outcome.of(simulation, hero) == Outcome.Result.ONGOING:
		if simulation.tick_count >= LIMIT:
			break
		simulation.step(commands)
		commands = []
		if _warned(simulation) and robot.range_float(0.0, 1.0) < careful:
			commands = [SimCommand.move(hero, _way_out(simulation, hero, boss, robot))]
			back_at = simulation.actor(boss).strike_tick
		elif back_at == simulation.tick_count:
			commands = [SimCommand.attack(hero, boss)]
	return Outcome.of(simulation, hero)


func _warned(simulation: Simulation) -> bool:
	return simulation.events.any(
		func(event: SimEvent) -> bool: return event.kind == SimEvent.Kind.PREPARE
	)


## Into the middle of a ring, away from the slam, or aside from the lane that is aimed at it, to
## one side or the other.
func _way_out(simulation: Simulation, hero: int, boss: int, robot: Rng) -> Vector2:
	var from := simulation.actor(hero).position
	var away := simulation.actor(boss).position.direction_to(from)
	var used := simulation.actor(boss).attack
	if used.inner_reach > 0.0:
		return simulation.actor(boss).position + away * used.inner_reach * 0.6
	if used.directions > 1:
		var side := 1.0 if robot.range_int(0, 1) == 0 else -1.0
		return from + away.orthogonal() * side * 1.2
	return from + away * 3.0
