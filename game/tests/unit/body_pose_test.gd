extends GdUnitTestSuite
## A body moves with what the simulation says happened to its actor, tick by tick.

const HERO := "res://features/hero/hero.tscn"
const STATS: ActorStats = preload("res://features/hero/hero.tres")

var _world: World
var _hero: Hero
var _pose: BodyPose
var _id: int
var _foe: int


func before_test() -> void:
	_world = auto_free(World.new())
	_world.allows_developer = true
	_world.start(Rect2(-8, -8, 16, 16))
	_id = _world.simulation.add_actor(STATS, Vector2.ZERO)
	_foe = _world.simulation.add_actor(STATS, Vector2(1, 0))
	_hero = auto_free(load(HERO).instantiate())
	_hero.follow(_world, _id)
	_pose = _hero.get_node("Pose")


func test_it_moves_while_its_actor_walks_and_rests_when_it_stops() -> void:
	_world.send(SimCommand.move(_id, Vector2(-0.5, 0)))
	_step()
	assert_that(_pose.transform).is_not_equal(Transform3D.IDENTITY)

	for tick in 20:
		_step()
	assert_that(_pose.transform).is_equal(Transform3D.IDENTITY)


func test_the_hit_is_seen_on_the_tick_of_the_damage() -> void:
	_world.send(SimCommand.attack(_foe, _id))

	_step()

	assert_int(_world.simulation.actor(_id).health.current).is_less(STATS.max_health)
	assert_float(_pose.position.length()).is_greater(0.05)


func test_an_attack_goes_toward_the_target_whatever_the_body_faces() -> void:
	_hero.basis = Basis.looking_at(Vector3.BACK)
	_world.send(SimCommand.attack(_id, _foe))

	_step()

	assert_float((_hero.basis * _pose.position).x).is_greater(0.05)


func test_it_stands_still_while_no_tick_passes() -> void:
	_world.send(SimCommand.attack(_foe, _id))
	_step()
	var held := _pose.transform

	_hero.refresh()
	_hero.refresh()

	assert_that(_pose.transform).is_equal(held)


func test_a_dead_body_falls_and_then_leaves_the_screen() -> void:
	_world.send(SimCommand.kill(_id))
	_step()
	assert_bool(_hero.visible).is_true()

	for tick in _pose.moves.die_ticks:
		_step()

	assert_bool(_hero.visible).is_false()


func test_a_new_run_starts_at_rest() -> void:
	var rest := _pose.transform
	_world.send(SimCommand.kill(_id))
	_step()
	_world.start(Rect2(-8, -8, 16, 16))
	_id = _world.simulation.add_actor(STATS, Vector2.ZERO)

	_hero.refresh()

	assert_that(_pose.transform).is_equal(rest)
	assert_bool(_hero.visible).is_true()


func test_it_looks_at_whom_it_strikes_and_keeps_looking_there() -> void:
	_world.send(SimCommand.attack(_id, _foe))
	_step()
	assert_float(_front().x).is_greater(0.9)

	_world.send(SimCommand.kill(_foe))
	for tick in 40:
		_step()

	assert_vector(_front()).is_equal_approx(Vector3.RIGHT, Vector3.ONE * 0.001)


## The order is already gone when the tick ends, so only the hit tells where the blow went.
func test_it_looks_at_whom_it_kills_with_one_hit() -> void:
	var foe := _world.simulation.actor(_foe)
	foe.health.apply_damage(foe.health.current - 1)
	_world.send(SimCommand.attack(_id, _foe))

	_step()

	assert_bool(foe.health.is_dead()).is_true()
	assert_float(_front().x).is_greater(0.9)


func test_it_turns_a_little_each_tick_to_where_it_walks() -> void:
	_world.send(SimCommand.move(_id, Vector2(-3, 0)))
	_step()
	assert_float(_front().x).is_between(-0.9, -0.01)

	for tick in 12:
		_step()

	assert_vector(_front()).is_equal_approx(Vector3.LEFT, Vector3.ONE * 0.2)


func test_the_limbs_move_and_come_back_to_how_they_hang() -> void:
	var limbs := BodyPose.LIMBS.keys().map(_pose.get_node)
	var rest := limbs.map(_basis_of)
	_world.send(SimCommand.move(_id, Vector2(-0.5, 0)))
	for tick in 3:
		_step()
	for index in limbs.size():
		assert_that(_basis_of(limbs[index])).is_not_equal(rest[index])

	for tick in 20:
		_step()

	assert_array(limbs.map(_basis_of)).is_equal(rest)


func test_a_shot_is_seen_on_the_tick_the_arrow_leaves() -> void:
	var stats: ActorStats = load("res://features/archer/archer.tres")
	var id := _world.simulation.add_actor(stats, Vector2(5, 0))
	var archer: Enemy = Enemy.add_to(self, _world, id)
	auto_free(archer)
	_world.send(SimCommand.attack(id, _id))

	for tick in stats.attack.prepare_ticks + 1:
		_world.step()
	archer.refresh()

	# The hero is toward -X, and a bow kicks back.
	assert_float((archer.get_node("Pose") as Node3D).position.x).is_greater(0.05)


## A body of an added enemy stays until the next frame, and a tick can come first.
func test_a_tick_of_a_run_without_its_actor_is_no_error() -> void:
	_world.start(Rect2(-8, -8, 16, 16))

	await assert_error(_world.step).is_success()


func _step() -> void:
	_world.step()
	_hero.refresh()


func _basis_of(limb: Node3D) -> Basis:
	return limb.basis


## Where the front of the body is, in the world.
func _front() -> Vector3:
	return -(_hero.basis * _pose.basis).z
