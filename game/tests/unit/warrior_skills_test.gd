extends GdUnitTestSuite
## The parry and the earthquake of the warrior: the wait given back and the stun of a boss.

const PARRY := 3
const QUAKE := 4


func test_a_parried_hit_gives_half_of_the_wait_back_once() -> void:
	var simulation := _fight()

	simulation.step([SimCommand.skill_at(1, PARRY, Vector2.RIGHT)])
	StrikeRules.damage(simulation, simulation.actor(2), simulation.actor(1), _hit())
	simulation.step()

	assert_int(simulation.actor(1).ready_at["parry"]).is_equal(241)
	assert_int(simulation.actor(1).health.current).is_equal(100)


func test_the_guard_of_a_dead_or_late_actor_stops_nothing() -> void:
	var simulation := _fight()

	StrikeRules.damage(simulation, simulation.actor(2), simulation.actor(1), _hit())

	assert_int(simulation.actor(1).health.current).is_equal(90)


func test_a_boss_is_stunned_half_a_second_and_not_again_within_five() -> void:
	var simulation := _fight()
	var boss := simulation.actor(2)
	boss.stats.volley = _hit()
	simulation.actor(1).filled = 25

	simulation.step([SimCommand.skill_at(1, QUAKE)])
	assert_int(boss.elements.shocked_until).is_equal(31)
	while simulation.tick_count < 200:
		simulation.step()
	simulation.actor(1).filled = 25
	simulation.step([SimCommand.skill_at(1, QUAKE)])

	assert_int(boss.elements.shocked_until).is_equal(31)


func test_the_earthquake_waits_for_the_defeats() -> void:
	var simulation := _fight()

	simulation.step([SimCommand.skill_at(1, QUAKE)])

	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.SKILL_NOT_READY)


func _hit() -> AttackStats:
	var used := AttackStats.new()
	used.damage = 10
	return used


## The hero and an enemy next to it that does nothing.
func _fight() -> Simulation:
	var simulation := Simulation.new(1, Rect2(-10, -10, 20, 20))
	var hero: ActorStats = load("res://features/hero/hero.tres").duplicate()
	hero.side = 1
	simulation.add_actor(hero, Vector2.ZERO)
	simulation.add_actor(_foe(), Vector2(2, 0))
	return simulation


func _foe() -> ActorStats:
	var foe := ActorStats.new()
	foe.max_health = 500
	foe.side = 2
	foe.attack = AttackStats.new()
	return foe


func test_the_parry_faces_who_prepares_a_hit_before_a_nearer_enemy() -> void:
	var simulation := _fight()
	var attacker := simulation.actor(simulation.add_actor(_foe(), Vector2(-5, 0)))
	attacker.preparing = 1
	attacker.strike_tick = 100

	simulation.step([SimCommand.skill_at(1, PARRY)])

	assert_vector(simulation.actor(1).guard.way).is_equal(Vector2.LEFT)


func test_the_parry_does_not_face_an_enemy_behind_a_wall() -> void:
	var simulation := _fight()
	simulation.floor_map = FloorMap.new(Vector2i(-3, 0), PackedStringArray(["..#..."]))
	simulation.actor(1).position = Vector2(0.5, 0.5)
	simulation.actor(2).position = Vector2(2.5, 0.5)
	simulation.add_actor(_foe(), Vector2(-2.5, 0.5))

	simulation.step([SimCommand.skill_at(1, PARRY)])

	assert_vector(simulation.actor(1).guard.way).is_equal(Vector2.RIGHT)
