extends GdUnitTestSuite
## Which hint of the first run is useful, what counts as done, and which control its text names.

const HERO: ActorStats = preload("res://features/hero/hero.tres")
const POTION: Item = preload("res://features/potion/healing_potion.tres")
const NOBODY := INF


func test_walking_is_the_first_thing_to_explain() -> void:
	assert_str(HintRules.wanted({}, HintMoment.new(_hero()))).is_equal("WALK")


func test_the_most_urgent_goes_first() -> void:
	var moment := HintMoment.new(_hero())
	moment.hero.health.apply_damage(moment.hero.health.maximum / 2)
	Potions.take(moment.hero, POTION)
	moment.warned = true
	moment.opened = ["parry"]
	moment.ready_slot = 0
	moment.near = HintRules.CROWD
	moment.in_view = true
	moment.exit_known = true
	var skipped := {}
	var order: Array[String] = []

	while HintRules.wanted(skipped, moment) != HintRules.NONE:
		order.append(HintRules.wanted(skipped, moment))
		skipped[order.back()] = true

	var urgent: Array[String] = ["DASH", "DRINK", "OPENED_parry", "SKILL"]
	var rest: Array[String] = ["ATTACK", "EXIT", "WALK"]
	assert_array(order).is_equal(urgent + rest)


func test_two_enemies_are_no_reason_for_a_skill() -> void:
	var moment := HintMoment.new(_hero())
	moment.ready_slot = 0
	moment.near = HintRules.CROWD - 1

	assert_str(HintRules.wanted({}, moment)).is_equal("WALK")


func test_a_walk_of_some_meters_is_done_but_a_step_is_not() -> void:
	var progress := HintProgress.new()
	var hero := _hero()
	hero.order = SimActor.Order.MOVE
	progress.done_by(hero)

	hero.position = Vector2(0.5, 0)
	assert_array(progress.done_by(hero)).is_empty()
	hero.position = Vector2(2.5, 0)
	assert_array(progress.done_by(hero)).contains_exactly(["WALK"])


func test_an_attack_a_dash_a_drink_and_a_skill_are_done() -> void:
	var progress := HintProgress.new()
	var hero := _hero()
	Potions.take(hero, POTION)
	assert_array(progress.done_by(hero)).is_empty()

	hero.order = SimActor.Order.ATTACK
	assert_array(progress.done_by(hero)).contains_exactly(["ATTACK"])
	hero.order = SimActor.Order.NONE
	hero.dash = Dash.new()
	assert_array(progress.done_by(hero)).contains_exactly(["DASH"])
	hero.dash = null
	hero.potions = 0
	assert_array(progress.done_by(hero)).contains_exactly(["DRINK"])
	hero.ready_at["parry"] = 90
	assert_array(progress.done_by(hero)).contains_exactly(["SKILL", "OPENED_parry"])


func test_every_hint_has_its_words_for_every_device_in_both_languages() -> void:
	var keys: Array[String] = []
	for hint: int in HintRules.Hint.values():
		for device: int in HintDevice.Kind.values():
			keys.append(HintRules.key(hint, device))
	for hero_class: HeroClass in HeroClasses.playable():
		var stats := hero_class.armed_stats()
		for slot in range(stats.skills_at_first, stats.skills.size()):
			keys.append("HINT_DOES_" + stats.skills[slot].command_name())
	for locale: String in ["en", "pt_BR"]:
		var texts: Translation = load("res://features/language/texts.%s.translation" % locale)
		for key: String in keys:
			assert_str(str(texts.get_message(key))).override_failure_message(key).is_not_empty()


func test_the_exit_hints_name_the_sign_as_it_reads() -> void:
	for locale: String in ["en", "pt_BR"]:
		var texts: Translation = load("res://features/language/texts.%s.translation" % locale)
		var sign := str(texts.get_message("EXIT"))
		for device: int in HintDevice.Kind.values():
			var key := HintRules.key(HintRules.Hint.EXIT, device)
			assert_str(str(texts.get_message(key))).contains(sign)


func test_the_last_input_tells_the_device() -> void:
	var keys := HintDevice.Kind.KEYS
	var touch := HintDevice.Kind.TOUCH
	var emulated := InputEventMouseButton.new()
	emulated.device = InputEvent.DEVICE_ID_EMULATION
	var shaken := InputEventJoypadMotion.new()
	shaken.axis_value = 0.1

	assert_int(HintDevice.of(InputEventScreenTouch.new(), keys)).is_equal(touch)
	assert_int(HintDevice.of(InputEventKey.new(), touch)).is_equal(keys)
	assert_int(HintDevice.of(InputEventMouseButton.new(), touch)).is_equal(keys)
	assert_int(HintDevice.of(InputEventJoypadButton.new(), keys)).is_equal(HintDevice.Kind.PAD)
	assert_int(HintDevice.of(emulated, touch)).is_equal(touch)
	assert_int(HintDevice.of(shaken, keys)).is_equal(keys)


func _hero() -> SimActor:
	var simulation := Simulation.new(1, Rect2(-20, -20, 40, 40))
	return simulation.actor(simulation.add_actor(HERO, Vector2.ZERO))
