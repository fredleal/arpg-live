extends "res://tests/unit/resume_run_suite.gd"
## The hero of a run comes from a class file (`HeroClass`).

const ROGUES := "res://tests/classes/"
const CLASSES := "res://features/classes/"
const SWORD: Weapon = preload("res://features/weapons/sword.tres")


func after_test() -> void:
	super()
	HeroClasses.folder = CLASSES


func test_the_warrior_is_named_in_both_languages_and_fights_with_the_sword() -> void:
	var warrior := HeroClasses.named("warrior")

	var stats := warrior.armed_stats()

	assert_array(warrior.names.keys()).contains_exactly_in_any_order(Language.CHOICES)
	assert_object(stats.attack).is_same(SWORD.attack)
	assert_object(stats.quick).is_same(SWORD.quick)
	assert_int(stats.max_health).is_equal(100)
	assert_array(warrior.skills).contains_exactly(["blow", "quick", "dash"])


func test_an_unknown_name_is_the_warrior() -> void:
	for name: String in ["", "bard", "../weapons/sword"]:
		assert_str(HeroClasses.named(name).id()).is_equal("warrior")


func test_the_address_chooses_the_class() -> void:
	assert_str(HeroClasses.in_query("?class=warrior&seed=3").id()).is_equal("warrior")
	assert_str(HeroClasses.in_query("?class=bard").id()).is_equal("warrior")
	HeroClasses.folder = ROGUES
	assert_str(HeroClasses.in_query("?class=rogue").id()).is_equal("rogue")


func test_a_fourth_class_is_a_data_file_only() -> void:
	HeroClasses.folder = ROGUES
	var rogue := HeroClasses.named("rogue")

	var play := DungeonPlay.new(3, rogue)
	play.limit = 600
	var result := play.play()
	var hero: Dictionary = play.recording["actors"][0]

	assert_dict(result["failure"]).is_empty()
	assert_str(play.recording["class"]).is_equal("rogue")
	assert_int(hero["max_health"]).is_equal(70)
	assert_float(hero["attack"]["arrow_speed"]).is_equal(12.0)


func test_the_class_is_in_the_recording_the_hash_and_the_snapshot() -> void:
	var play := DungeonPlay.new(3)
	play.limit = 120
	play.play()

	var replayed := Recording.replay(play.recording, DataCheck.new())
	var restored := Snapshot.restore(Snapshot.take(replayed))

	assert_str(replayed.hero_class).is_equal("warrior")
	assert_str(restored.hero_class).is_equal("warrior")
	assert_str(StateHash.text(replayed)).contains("class warrior\n")


func test_data_without_a_class_has_the_hash_it_had() -> void:
	var simulation := Simulation.new(1, Rect2(0, 0, 4, 4))

	assert_str(StateHash.text(simulation)).not_contains("class")
	assert_bool(Recording.of_start(simulation).has("class")).is_false()


func test_a_kept_run_goes_on_with_its_class() -> void:
	var game := _open()
	HeroClasses.folder = ROGUES
	var descent := DungeonDescent.new(5, HeroClasses.named("rogue"))
	descent.enter(_world(game), [])
	var kept := _kept(_world(game).simulation)

	var next := DungeonDescent.new(5)
	next.resume(_world(game), kept.simulation, 1, kept.tally)
	next.go_down(_world(game))

	assert_str(_world(game).simulation.hero_class).is_equal("rogue")


func test_a_run_kept_without_a_class_goes_on_as_a_warrior() -> void:
	var game := _open()
	_world(game).simulation.hero_class = ""
	var kept := _kept(_world(game).simulation)

	var next := DungeonDescent.new(5)
	next.resume(_world(game), kept.simulation, 1, kept.tally)
	next.go_down(_world(game))

	assert_str(_world(game).simulation.hero_class).is_equal("warrior")


func test_the_published_game_plays_the_warrior_with_its_sword() -> void:
	var game := _open()

	var simulation := _world(game).simulation
	var arm: MeshInstance3D = game.get_node("Hero/Pose/ArmRight")
	var hero: Hero = game.get_node("Hero")
	await get_tree().process_frame
	await get_tree().process_frame

	assert_str(simulation.hero_class).is_equal("warrior")
	assert_object(simulation.actor(1).stats.quick).is_same(SWORD.quick)
	assert_object(arm.mesh).is_same(hero.sword_arm)
	assert_bool(game.has_node("Attack/Button")).is_true()


func test_a_class_link_does_not_replace_a_kept_run_unasked() -> void:
	var screens := {
		"?class=rogue": GameMenu.Screen.TITLE, "?class=rogue&seed=3": GameMenu.Screen.LINK
	}
	for query: String in screens:
		assert_int(LinkQuestion.first_screen(query, true)).is_equal(screens[query])
		assert_int(LinkQuestion.first_screen(query, false)).is_equal(GameMenu.Screen.NONE)


func _kept(simulation: Simulation) -> KeptRun:
	var run := KeptRun.new()
	run.simulation = simulation
	run = KeptRun.read(run.write())
	assert_str(run.refusal).is_empty()
	return run


func test_a_swing_that_hits_two_breaks_no_rule() -> void:
	var simulation := Simulation.new(1, Rect2(-5, -5, 10, 10))
	simulation.add_actor(HeroClasses.named("warrior").armed_stats(), Vector2.ZERO)
	for x: float in [-0.5, 0.5]:
		simulation.add_actor(DungeonRun.HERO_STATS, Vector2(x, -1.2))
	var check := FightCheck.new(simulation)

	simulation.step([SimCommand.attack(1, 2)])

	var hits := func(event: SimEvent) -> bool: return event.kind == SimEvent.Kind.HIT
	assert_int(simulation.events.filter(hits).size()).is_equal(2)
	assert_dict(check.after_tick()).is_empty()
