extends GdUnitTestSuite
## The abilities on command come from the list of abilities of an actor (ADR 0059).

const LEAP := preload("res://tests/abilities/leap.tres")


func test_the_hero_has_the_dash_and_the_blow_in_the_list() -> void:
	var hero: ActorStats = load("res://features/hero/hero.tres")

	assert_object(hero.command("dash")).is_instanceof(DashAbility)
	assert_object(hero.command("blow")).is_instanceof(BlowAbility)
	assert_object(hero.dash).is_not_null()


func test_a_new_ability_on_command_is_one_class_and_one_file() -> void:
	var simulation := _with_a_leaper()

	simulation.step([SimCommand.use_at(1, "leap", Vector2.RIGHT)])

	assert_float(simulation.actor(1).position.x).is_equal(2.0)
	assert_str(StateHash.text(simulation)).contains("ready 1 leap 61\n")


func test_it_waits_for_its_cooldown() -> void:
	var simulation := _with_a_leaper()
	simulation.step([SimCommand.use_at(1, "leap", Vector2.RIGHT)])

	simulation.step([SimCommand.use_at(1, "leap", Vector2.RIGHT)])

	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.SKILL_NOT_READY)


func test_an_actor_without_it_cannot_use_it() -> void:
	var simulation := Simulation.new(1, Rect2(-20, -20, 40, 40))
	var stats := _leaper()
	stats.abilities = []
	simulation.add_actor(stats, Vector2.ZERO)

	simulation.step([SimCommand.use(1, "leap")])

	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.NO_SKILL)


func test_the_hash_keeps_the_quick_and_the_blow_of_each_actor_together() -> void:
	var stats := _leaper()
	stats.abilities = []
	stats.quick = AttackStats.new()
	stats.blow = AttackStats.new()
	var simulation := Simulation.new(1, Rect2(-20, -20, 40, 40))
	for id: int in [1, 2]:
		simulation.add_actor(stats, Vector2(id * 3, 0))
		simulation.actor(id).quick_ready = 9
		simulation.actor(id).blow_ready = 9

	var text := StateHash.text(simulation)

	assert_str(text).contains("quick 1 9\nblow 1 0 9\nquick 2 9\nblow 2 0 9\n")


func test_data_names_it_in_commands_and_actors() -> void:
	var check := DataCheck.new()
	var written := CommandData.write(SimCommand.use_at(1, "leap", Vector2.RIGHT))

	var read := CommandData.read(written, "command", check)
	var stats := ActorData.read_stats(ActorData.write(_leaper(), Vector2.ZERO, 0), "actor", check)

	assert_dict(written).is_equal({"actor": 1, "use": "leap", "at": [1.0, 0.0]})
	assert_str(read.skill).is_equal("leap")
	assert_object(stats.command("leap")).is_same(LEAP)


func test_data_cannot_name_what_is_no_file_of_the_book() -> void:
	assert_object(AbilityBook.find("../abilities/leap")).is_null()
	assert_object(AbilityBook.find("flee")).is_null()


func test_only_the_use_of_an_ability_has_an_at() -> void:
	var check := DataCheck.new()

	CommandData.read({"actor": 1, "blow": true, "at": [1.0, 0.0]}, "command", check)

	assert_str(check.errors[0]).contains("only 'use' and 'skill' have an 'at'")


func test_a_hunter_with_one_still_fights_as_before() -> void:
	var simulation := Simulation.new(1, Rect2(-20, -20, 40, 40))
	var bystander := _leaper()
	bystander.abilities = []
	var prey := simulation.add_actor(bystander, Vector2.ZERO)
	var stats := _leaper()
	stats.attack = AttackStats.new()
	stats.attack.damage = 1
	stats.attack.reach = 1.0
	var hunter := simulation.add_actor(stats, Vector2(3, 0))
	simulation.hunt(hunter, prey)

	simulation.step()

	assert_float(simulation.actor(hunter).position.x).is_less(3.0)


func _with_a_leaper() -> Simulation:
	var simulation := Simulation.new(1, Rect2(-20, -20, 40, 40))
	simulation.add_actor(_leaper(), Vector2.ZERO)
	return simulation


func _leaper() -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = 3.0
	stats.max_health = 10
	stats.detection = 10.0
	stats.abilities = [LEAP]
	return stats
