extends GdUnitTestSuite
## What a player sees of a fight: one effect per hit, and the dead leave the screen.

const EFFECTS := "res://features/combat/combat_effects.tscn"

var _world: World
var _effects: CombatEffects
var _body: Node3D
var _attacker: int
var _target: int


func before_test() -> void:
	_world = auto_free(World.new())
	_world.start(Rect2(-8, -8, 16, 16))
	var attacker := ActorStats.new()
	attacker.max_health = 10
	attacker.attack = AttackStats.new()
	attacker.attack.damage = 5
	attacker.attack.reach = 2.0
	attacker.attack.cooldown_ticks = 2
	var target := ActorStats.new()
	target.max_health = 10
	_attacker = _world.simulation.add_actor(attacker, Vector2.ZERO)
	_target = _world.simulation.add_actor(target, Vector2(1, 0))
	_body = auto_free(Node3D.new())
	_effects = auto_free(load(EFFECTS).instantiate())
	add_child(_effects)
	_effects.follow(_world)
	_effects.track(_target, _body)


func test_one_effect_per_hit_event_where_the_target_stands() -> void:
	_world.send(SimCommand.attack(_attacker, _target))

	_world.step()
	assert_int(_effects.get_child_count()).is_equal(1)
	var flash: Node3D = _effects.get_child(0)
	assert_vector(flash.position).is_equal(Vector3(1, CombatEffects.HIT_HEIGHT, 0))

	_world.step()
	assert_int(_effects.get_child_count()).is_equal(1)

	_world.step()
	assert_int(_effects.get_child_count()).is_equal(2)


func test_an_effect_goes_away_on_its_own() -> void:
	_world.send(SimCommand.attack(_attacker, _target))
	_world.step()
	var flash := _effects.get_child(0)

	await await_millis(int(HitFlash.SECONDS * 1000) + 200)

	assert_bool(is_instance_valid(flash)).is_false()


func test_the_body_disappears_when_its_actor_dies() -> void:
	_world.send(SimCommand.attack(_attacker, _target))

	_world.step()
	assert_bool(_body.visible).is_true()
	_world.step()
	_world.step()

	assert_bool(_body.visible).is_false()


func test_a_preparation_neither_flashes_nor_hides_the_body() -> void:
	_world.simulation.actor(_attacker).stats.attack.prepare_ticks = 5
	_effects.track(_attacker, _body)
	_world.send(SimCommand.attack(_attacker, _target))

	_world.step()

	assert_int(_effects.get_child_count()).is_equal(0)
	assert_bool(_body.visible).is_true()
