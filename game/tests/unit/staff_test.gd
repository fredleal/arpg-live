extends GdUnitTestSuite
## The staff: the aim of its spell, what is kept of it, how it looks and how the robot plays it.

const SCENE := "res://tests/scenes/staff.tscn"
const STAFF: Weapon = preload("res://features/weapons/staff.tres")
const FAIRY: CompanionStats = preload("res://features/companion/fairy.tres")


func test_the_staff_makes_the_hero_weaker_up_close() -> void:
	var simulation := _set_up()

	assert_int(simulation.actor(1).health.maximum).is_equal(Trial.HERO_HEALTH * 70 / 100)


func test_an_aim_beyond_reach_is_cut_back_to_it() -> void:
	var simulation := _set_up()
	var from := simulation.actor(1).position

	simulation.step([SimCommand.cast(1, from + Vector2(50, 0))] as Array[SimCommand])

	var at := simulation.actor(1).blow_at
	assert_float(at.distance_to(from)).is_less_equal(STAFF.strong.reach + 0.001)
	assert_float(at.x).is_greater(from.x)


func test_without_an_aim_or_an_enemy_in_reach_no_cooldown_is_spent() -> void:
	var simulation := _set_up()

	simulation.step([SimCommand.blow(1)] as Array[SimCommand])

	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.NO_AIM)
	assert_int(simulation.actor(1).blow_strike).is_equal(0)


func test_an_aimed_spell_is_written_and_read_back() -> void:
	var data := CommandData.write(SimCommand.cast(1, Vector2(2, 3)))
	var check := DataCheck.new()

	var read := CommandData.read(data, "command", check)

	assert_array(check.errors).is_empty()
	assert_bool(read.aimed).is_true()
	assert_vector(read.point).is_equal(Vector2(2, 3))


func test_a_snapshot_keeps_a_spell_that_is_being_cast() -> void:
	var simulation := _set_up()
	simulation.step([SimCommand.cast(1, Vector2(5, 5))] as Array[SimCommand])

	var restored := Snapshot.restore(Snapshot.take(simulation))

	assert_str(StateHash.text(restored)).contains("spell 1 5000 5000")
	assert_str(StateHash.of(restored)).is_equal(StateHash.of(simulation))


func test_the_robot_steps_away_while_the_next_bolt_is_not_ready() -> void:
	var simulation := _set_up()
	var hero := simulation.actor(1)
	var enemy := simulation.add_actor(Trial.HERO.duplicate(), hero.position + Vector2(1.5, 0))
	var near: Array[SimActor] = [simulation.actor(enemy)]
	var danger := RobotDanger.new(RobotEyes.new(TrialRobot.HABITS), 0.3)
	hero.last_attack_tick = simulation.tick_count

	var away := RobotRanged.step_back(simulation, hero, near, danger)

	assert_float(away.distance_to(near[0].position)).is_greater(1.5)


func test_the_test_scene_shows_a_bolt_and_the_circle_of_a_spell() -> void:
	var runner := scene_runner(SCENE)
	await runner.simulate_frames(2)

	var effects: CombatEffects = runner.scene().get_node("CombatEffects")

	assert_vector(effects.magic.shown()).is_equal(Vector3i(1, 1, 0))
	assert_bool((runner.scene().get_node("Blow/Area") as Node3D).visible).is_false()


## The hero of the prototype with the staff, and nobody else.
func _set_up() -> Simulation:
	var simulation := Simulation.new(1, Trial.bounds())
	Trial.set_up(simulation, FAIRY, ElementState.Element.FIRE, STAFF)
	simulation.waves = WaveRun.new()
	simulation.companion = null
	return simulation
