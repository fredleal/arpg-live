extends GdUnitTestSuite

## In the prototype every attack can be walked out of: a robot that only walks and attacks loses far
## less than one that stands and fights.

const HERO := Outcome.HERO
const ENEMY: ActorStats = preload("res://features/trial/trial_enemy.tres")
const ARCHER: ActorStats = preload("res://features/trial/trial_archer.tres")


func test_walking_out_of_attacks_loses_at_most_a_third_of_standing() -> void:
	for size: int in [5, 10]:
		var robot := CarefulRobot.new(TrialRobot.HABITS)
		robot.uses_skills = false
		var walking := _lost(size, robot.commands)
		var standing := _lost(size, WalkOut.standing)
		print("group of %d: walking lost %d, standing lost %d" % [size, walking, standing])

		assert_int(standing).is_greater(0)
		assert_int(walking * 3).is_less_equal(standing)


## The health the hero loses against a group, until the group or the hero is dead.
func _lost(size: int, robot: Callable) -> int:
	var simulation := WalkOut.group(size)
	var hero := simulation.actor(HERO)
	for tick in 120 * Simulation.TICKS_PER_SECOND:
		if Outcome.of(simulation, HERO) != Outcome.Result.ONGOING:
			break
		simulation.step(robot.call(simulation))
	assert_bool(simulation.near.living.size() == 1 or hero.health.is_dead()).is_true()
	return hero.health.maximum - hero.health.current


func test_a_run_keeps_the_turns_in_its_recording_and_its_hash() -> void:
	var simulation := WalkOut.group(10)
	var recording := Recording.of_start(simulation)
	simulation.step()
	for tick in 90:
		simulation.step()

	assert_int(recording["close_attackers"]).is_equal(2)
	assert_str(StateHash.text(simulation)).contains("turns 2\n")


func test_no_more_than_two_enemies_prepare_at_once() -> void:
	var simulation := WalkOut.group(10)
	var most := 0
	for tick in 600:
		simulation.step()
		var preparing := simulation.near.living.filter(
			func(each: SimActor) -> bool:
				return each.preparing != 0 and CloseTurns.is_close(each.attack)
		)
		most = maxi(most, preparing.size())

	assert_int(most).is_equal(2)


func test_a_frozen_stunned_or_blinded_enemy_takes_no_turn() -> void:
	for effect: String in ["frozen_until", "shocked_until", "blind_until"]:
		var simulation := Simulation.new(1, WalkOut.BOUNDS)
		simulation.reactions = Trial.REACTIONS
		simulation.close_attackers = 2
		var hero := simulation.add_actor(Trial.HERO, Vector2.ZERO)
		for at: Vector2 in [Vector2(1.2, 0), Vector2(-1.2, 0), Vector2(0, 1.4), Vector2(0, -1.4)]:
			var id := simulation.add_actor(TrialFloor._enemy(WalkOut.ENEMY), at)
			simulation.hunt(id, hero)
		simulation.actor(2).elements.set(effect, 180)
		simulation.actor(3).elements.set(effect, 180)

		simulation.step()

		assert_int(simulation.actor(4).preparing).is_equal(hero)
		assert_int(simulation.actor(5).preparing).is_equal(hero)
