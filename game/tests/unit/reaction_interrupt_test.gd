extends GdUnitTestSuite
## What a freeze or a blindness does to an actor that is busy with something else.

const TABLE := preload("res://features/elements/reactions.tres")

var _simulation: Simulation
var _actor: SimActor


func before_test() -> void:
	_simulation = Simulation.new(1, Rect2(-20, -20, 40, 40))
	_simulation.reactions = TABLE
	var stats := ActorStats.new()
	stats.max_health = 100
	stats.detection = 10.0
	stats.dash = DashStats.new()
	stats.dash.distance = 3.0
	stats.dash.ticks = 10
	stats.dash.cooldown_ticks = 1000
	stats.blow = AttackStats.new()
	stats.blow.prepare_ticks = 20
	_actor = _simulation.actor(_simulation.add_actor(stats, Vector2.ZERO))


func test_a_freeze_keeps_the_cooldown_of_a_dash() -> void:
	_simulation.step([SimCommand.dash(1, Vector2.RIGHT)])
	_set_off(ElementState.Element.WATER)
	for tick in 100:
		_simulation.step()
	_simulation.step([SimCommand.dash(1, Vector2.RIGHT)])
	assert_str(_simulation.ignored[0]["reason"]).is_equal(CommandRules.DASH_NOT_READY)


func test_a_blind_actor_ends_its_dash() -> void:
	_simulation.step([SimCommand.dash(1, Vector2.RIGHT)])
	_blind()
	for tick in 10:
		_simulation.step()
	assert_float(_actor.position.x).is_equal_approx(3.0, 0.001)


func test_blindness_gives_up_a_blow_and_allows_no_new_one() -> void:
	_simulation.step([SimCommand.blow(1)])
	_blind()
	assert_int(_actor.blow_strike).is_equal(0)
	_simulation.step([SimCommand.blow(1)])
	assert_str(_simulation.ignored[0]["reason"]).is_equal(CommandRules.BLIND)


func test_a_freeze_keeps_the_stun_of_a_charger() -> void:
	_actor.charge = Charge.new()
	_actor.charge.phase = Charge.Phase.STUN
	_actor.charge.stun_until = 500
	_set_off(ElementState.Element.WATER)
	assert_object(_actor.charge).is_not_null()


func test_a_blind_seeker_chooses_no_prey() -> void:
	_actor.stats.seeks = true
	_simulation.add_actor(_actor.stats.duplicate(), Vector2.RIGHT)
	_blind()
	_simulation.step()
	assert_int(_actor.prey).is_equal(0)


## The reaction of `element` with itself, on the actor.
func _set_off(element: ElementState.Element) -> void:
	ElementRules.set_off(_simulation, _actor, _actor, TABLE.find(element, element))


## Set directly: steam only reaches enemies of who sets it off.
func _blind() -> void:
	var steam := TABLE.find(ElementState.Element.WATER, ElementState.Element.FIRE)
	ElementRules.blind(_simulation, _actor, steam)
