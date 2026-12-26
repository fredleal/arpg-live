extends GdUnitTestSuite
## What a player sees of a fight: a number per hit, a shake after a strong one, and the dead leave
## the screen.

const EFFECTS := "res://features/combat/combat_effects.tscn"
const CROWD := 50

var _world: World
var _effects: CombatEffects
var _body: Node3D
var _hero: int
var _enemy: int


func before_test() -> void:
	_world = auto_free(World.new())
	_start_run()
	_body = auto_free(Node3D.new())
	_effects = auto_free(load(EFFECTS).instantiate())
	add_child(_effects)
	_effects.shake.choice_path = create_temp_dir("combat_effects").path_join("none.json")
	_effects.follow(_world)
	_effects.track(_enemy, _body)


func test_a_hit_shows_its_damage_where_the_target_stands() -> void:
	_world.send(SimCommand.attack(_hero, _enemy))

	_world.step()

	var numbers := _effects.numbers.shown()
	assert_int(numbers.size()).is_equal(1)
	assert_str(numbers[0].text).is_equal("5")
	assert_vector(numbers[0].on_floor).is_equal(Vector2(1, 0))
	assert_bool(numbers[0].on_hero).is_false()


func test_a_hit_on_the_hero_is_told_apart() -> void:
	_world.send(SimCommand.attack(_enemy, _hero))

	_world.step()

	var number := _effects.numbers.shown()[0]
	assert_bool(number.on_hero).is_true()
	# Not only the color tells it: the hero's loss has a sign.
	assert_str(number.text).starts_with("-")


func test_all_that_one_actor_loses_in_a_tick_is_one_number() -> void:
	for index in 3:
		var other := _add_fighter(Vector2(0, 1 + index), 5)
		_world.simulation.actor(other).stats.attack.reach = 10.0
		_world.send(SimCommand.attack(other, _hero))

	_world.step()

	assert_int(_effects.numbers.shown().size()).is_equal(1)
	assert_str(_effects.numbers.shown()[0].text).is_equal("-15")


func test_a_hit_without_damage_shows_nothing() -> void:
	_world.simulation.actor(_enemy).invincible = true
	_world.send(SimCommand.attack(_hero, _enemy))

	_world.step()

	assert_array(_effects.numbers.shown()).is_empty()


func test_fifty_hits_in_one_tick_show_fifty_numbers_without_a_new_node() -> void:
	for index in CROWD:
		var other := _add_fighter(Vector2(index % 10 - 5, 3 + float(index) / 10), 5)
		_world.simulation.actor(other).stats.attack.reach = 30.0
		_world.send(SimCommand.attack(_hero if index == 0 else other - 1, other))
	_world.simulation.actor(_hero).stats.attack.reach = 30.0
	_world.simulation.actor(_enemy).stats.attack.reach = 30.0
	var before := get_tree().get_node_count()

	_world.step()

	var hits := _world.simulation.events.filter(
		func(each: SimEvent) -> bool: return each.kind == SimEvent.Kind.HIT
	)
	assert_int(hits.size()).is_equal(CROWD)
	assert_int(get_tree().get_node_count()).is_equal(before)
	assert_int(_effects.numbers.shown().size()).is_equal(CROWD)


func test_a_strong_hit_shakes_and_a_weak_one_does_not() -> void:
	_world.send(SimCommand.attack(_hero, _enemy))
	_world.step()
	assert_vector(_effects.shake.offset_now()).is_equal(Vector2.ZERO)

	_world.simulation.actor(_hero).stats.attack.damage = 20
	for tick in 60:
		_world.step()
		if _effects.shake.offset_now() != Vector2.ZERO:
			break

	assert_vector(_effects.shake.offset_now()).is_not_equal(Vector2.ZERO)
	assert_bool(_effects.numbers.shown()[-1].strong).is_true()
	for tick in HitShake.TICKS:
		_world.simulation.actor(_hero).stats.attack.damage = 5
		_world.step()
	assert_vector(_effects.shake.offset_now()).is_equal(Vector2.ZERO)


func test_a_strong_hit_does_not_shake_when_the_player_turned_it_off() -> void:
	ShakeChoice.keep(false, _effects.shake.choice_path)
	_world.simulation.actor(_hero).stats.attack.damage = 50
	_world.send(SimCommand.attack(_hero, _enemy))

	_world.step()

	assert_vector(_effects.shake.offset_now()).is_equal(Vector2.ZERO)
	DirAccess.remove_absolute(_effects.shake.choice_path)


func test_a_new_run_forgets_the_hits_of_the_last_one() -> void:
	_world.simulation.actor(_hero).stats.attack.damage = 50
	_world.send(SimCommand.attack(_hero, _enemy))
	_world.step()

	_start_run()
	await get_tree().process_frame

	assert_array(_effects.numbers.shown()).is_empty()
	assert_vector(_effects.shake.offset_now()).is_equal(Vector2.ZERO)


func test_the_effects_change_nothing_in_the_run() -> void:
	var alone: World = auto_free(World.new())
	_start_run()
	var watched := _world
	_world = alone
	_start_run()
	for world: World in [watched, alone]:
		world.send(SimCommand.attack(_hero, _enemy))
		for tick in 40:
			world.step()

	assert_str(StateHash.of(watched.simulation)).is_equal(StateHash.of(alone.simulation))


func test_the_body_disappears_when_its_actor_dies() -> void:
	_world.simulation.actor(_hero).stats.attack.damage = 60
	_world.send(SimCommand.attack(_hero, _enemy))

	_world.step()
	assert_bool(_body.visible).is_true()
	_world.step()
	_world.step()

	assert_bool(_body.visible).is_false()


func _start_run() -> void:
	_world.start(Rect2(-8, -8, 16, 16))
	_hero = _add_fighter(Vector2.ZERO, 5)
	_enemy = _add_fighter(Vector2(1, 0), 5)


func _add_fighter(at: Vector2, damage: int) -> int:
	var stats := ActorStats.new()
	stats.max_health = 100
	stats.attack = AttackStats.new()
	stats.attack.damage = damage
	stats.attack.reach = 2.0
	stats.attack.cooldown_ticks = 2
	return _world.simulation.add_actor(stats, at)
