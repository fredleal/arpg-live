extends GdUnitTestSuite
## The four skills of the bar (ADR 0061): slots, cooldowns, refunds, the charge and the locks.

const SLOT_ONE := 1
const FINISHER := 4


func test_the_hero_has_four_skills_on_its_bar() -> void:
	var hero: ActorStats = load("res://features/hero/hero.tres")

	assert_int(hero.skills.size()).is_equal(4)
	assert_int(hero.skills[3].kills_to_fill()).is_equal(25)
	assert_int(hero.hit_refund_ticks).is_equal(18)
	assert_int(hero.skills_at_first).is_equal(2)


func test_a_slot_uses_its_skill_and_starts_its_own_cooldown() -> void:
	var simulation := _fight()

	simulation.step([SimCommand.skill_at(1, SLOT_ONE, Vector2.RIGHT)])

	assert_int(simulation.actor(2).health.current).is_equal(90)
	assert_str(StateHash.text(simulation)).contains("ready 1 test_one 181\n")
	assert_str(StateHash.text(simulation)).not_contains("test_two")


func test_it_waits_for_its_cooldown() -> void:
	var simulation := _fight()
	simulation.step([SimCommand.skill_at(1, SLOT_ONE, Vector2.RIGHT)])

	simulation.step([SimCommand.skill_at(1, SLOT_ONE, Vector2.RIGHT)])

	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.SKILL_NOT_READY)


func test_an_empty_slot_has_no_ability() -> void:
	var simulation := _fight()

	simulation.step([SimCommand.skill_at(1, 5, Vector2.RIGHT)])

	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.NO_SKILL)


func test_a_swing_that_lands_takes_time_off_every_cooldown_once() -> void:
	var simulation := _fight(2)
	simulation.actor(1).ready_at = {"test_one": 500, "test_two": 500}
	simulation.actor(1).stats.attack.arc_degrees = 180

	simulation.step([SimCommand.attack(1, 2)])

	assert_dict(simulation.actor(1).ready_at).is_equal({"test_one": 482, "test_two": 482})


func test_a_skill_takes_nothing_off() -> void:
	var simulation := _fight()
	simulation.actor(1).ready_at = {"test_two": 500}

	simulation.step([SimCommand.skill_at(1, SLOT_ONE, Vector2.RIGHT)])

	assert_int(simulation.actor(1).ready_at["test_two"]).is_equal(500)


func test_the_fourth_fills_with_defeated_enemies_and_says_so() -> void:
	var simulation := _fight(2)
	simulation.actor(1).filled = 23
	simulation.step([SimCommand.skill_at(1, FINISHER, Vector2.RIGHT)])
	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.SKILL_NOT_READY)

	simulation.step([SimCommand.kill(2)])
	assert_str(StateHash.text(simulation)).contains("filled 1 24\n")
	simulation.step([SimCommand.kill(3)])

	var full := simulation.events.filter(
		func(each: SimEvent) -> bool: return each.kind == SimEvent.Kind.FULL
	)
	assert_array(full).has_size(1)
	simulation.step([SimCommand.skill_at(1, FINISHER, Vector2.RIGHT)])
	assert_array(simulation.ignored).is_empty()
	assert_int(simulation.actor(1).filled).is_equal(0)


func test_a_locked_skill_is_ignored_by_slot_and_by_name() -> void:
	var simulation := _fight()
	simulation.actor(1).open_skills = 2

	simulation.step([SimCommand.skill_at(1, 3, Vector2.RIGHT), SimCommand.use(1, "test_three")])

	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.LOCKED)
	assert_str(simulation.ignored[1]["reason"]).is_equal(CommandRules.LOCKED)
	assert_str(StateHash.text(simulation)).contains("open 1 2\n")


func test_the_next_floor_opens_one_more_and_keeps_the_charge() -> void:
	var descent := Descent.new(1, DungeonRules.new(), null)
	var above := _fight()
	above.actor(1).open_skills = 2
	above.actor(1).filled = 1
	var brought := descent.go_down(above, 1)
	var below := _fight()

	descent.enter(below, 1, brought)

	assert_int(below.actor(1).open_skills).is_equal(3)
	assert_int(below.actor(1).filled).is_equal(1)


func test_a_recording_keeps_the_skills_the_charge_and_the_locks() -> void:
	var simulation := _fight()
	simulation.actor(1).open_skills = 2
	simulation.actor(1).filled = 1
	var recording := Recording.of_start(simulation)
	recording["commands"] = [{"tick": 1, "actor": 1, "skill": 1, "at": [1.0, 0.0]}]
	recording["ticks"] = 1
	var check := DataCheck.new()

	var replayed := Recording.replay(recording, check)
	simulation.step([SimCommand.skill_at(1, SLOT_ONE, Vector2.RIGHT)])

	assert_array(check.errors).is_empty()
	assert_str(StateHash.of(replayed)).is_equal(StateHash.of(simulation))
	assert_int(replayed.actor(1).stats.hit_refund_ticks).is_equal(18)


func test_a_kept_run_keeps_them_too() -> void:
	var simulation := _fight()
	simulation.actor(1).open_skills = 2
	simulation.actor(1).filled = 1
	simulation.step([SimCommand.skill_at(1, SLOT_ONE, Vector2.RIGHT)])

	var restored := Snapshot.restore(Snapshot.take(simulation))

	assert_str(StateHash.text(restored)).is_equal(StateHash.text(simulation))


## A hero with the four test skills and `enemies` beside it.
func _fight(enemies: int = 1) -> Simulation:
	var simulation := Simulation.new(1, Rect2(-20, -20, 40, 40), true)
	var stats := ActorData.read_stats(_hero_data(), "hero", DataCheck.new())
	simulation.add_actor(stats, Vector2.ZERO)
	var foe := ActorStats.new()
	foe.max_health = 100
	foe.side = 2
	for index in enemies:
		simulation.add_actor(foe, Vector2(1.0, index * 0.5))
	return simulation


func _hero_data() -> Dictionary:
	return {
		"position": [0, 0],
		"speed": 4.0,
		"max_health": 100,
		"detection": 0,
		"side": 1,
		"attack": {"damage": 1, "reach": 2.0, "cooldown_ticks": 30},
		"skills": ["test_one", "test_two", "test_three", "test_four"],
		"hit_refund_ticks": 18,
	}
