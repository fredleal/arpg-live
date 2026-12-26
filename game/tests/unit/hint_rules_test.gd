extends GdUnitTestSuite
## Which hint of the first run is useful, what counts as done, and which control its text names.

const HERO: ActorStats = preload("res://features/hero/hero.tres")
const POTION: Item = preload("res://features/potion/healing_potion.tres")
const NOBODY := INF


func test_walking_is_the_first_thing_to_explain() -> void:
	assert_int(HintRules.wanted(0, _hero(), NOBODY, false)).is_equal(HintRules.Hint.WALK)


func test_an_enemy_in_view_asks_for_the_attack_and_one_close_by_then_for_the_dash() -> void:
	var attacked := HintRules.bit(HintRules.Hint.ATTACK)

	assert_int(HintRules.wanted(0, _hero(), 2.0, true)).is_equal(HintRules.Hint.ATTACK)
	assert_int(HintRules.wanted(attacked, _hero(), 2.0, true)).is_equal(HintRules.Hint.DASH)
	assert_int(HintRules.wanted(attacked, _hero(), 9.0, true)).is_equal(HintRules.Hint.WALK)


func test_a_hurt_hero_with_a_potion_is_told_to_drink_first() -> void:
	var hero := _hero()
	hero.health.apply_damage(hero.health.maximum / 2)
	assert_int(HintRules.wanted(0, hero, 2.0, true)).is_equal(HintRules.Hint.ATTACK)

	Potions.take(hero, POTION)

	assert_int(HintRules.wanted(0, hero, 2.0, true)).is_equal(HintRules.Hint.DRINK)


func test_nothing_is_said_once_all_is_done() -> void:
	assert_int(HintRules.wanted(HintRules.ALL, _hero(), 2.0, true)).is_equal(HintRules.NONE)


func test_a_walk_of_some_meters_is_done_but_a_step_is_not() -> void:
	var progress := HintProgress.new()
	var hero := _hero()
	hero.order = SimActor.Order.MOVE
	progress.done_by(hero)

	hero.position = Vector2(0.5, 0)
	assert_int(progress.done_by(hero)).is_equal(0)
	hero.position = Vector2(2.5, 0)
	assert_int(progress.done_by(hero)).is_equal(HintRules.bit(HintRules.Hint.WALK))


func test_an_attack_a_dash_and_a_drink_are_done() -> void:
	var progress := HintProgress.new()
	var hero := _hero()
	Potions.take(hero, POTION)
	assert_int(progress.done_by(hero)).is_equal(0)

	hero.order = SimActor.Order.ATTACK
	assert_int(progress.done_by(hero)).is_equal(HintRules.bit(HintRules.Hint.ATTACK))
	hero.order = SimActor.Order.NONE
	hero.dash = Dash.new()
	assert_int(progress.done_by(hero)).is_equal(HintRules.bit(HintRules.Hint.DASH))
	hero.dash = null
	hero.potions = 0
	assert_int(progress.done_by(hero)).is_equal(HintRules.bit(HintRules.Hint.DRINK))


func test_every_hint_has_a_text_for_every_device_in_both_languages() -> void:
	for locale: String in ["en", "pt_BR"]:
		var texts: Translation = load("res://features/language/texts.%s.translation" % locale)
		for hint: int in HintRules.Hint.values():
			for device: int in HintDevice.Kind.values():
				var key := HintRules.key(hint, device)
				assert_str(str(texts.get_message(key))).is_not_empty()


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
