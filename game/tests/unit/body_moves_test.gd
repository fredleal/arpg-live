extends GdUnitTestSuite
## The four movements of a body, as a function of one moment.

var _moves: BodyMoves


func before_test() -> void:
	_moves = BodyMoves.new()
	_moves.stride_meters = 1.0
	_moves.bob_meters = 0.2
	_moves.attack_ticks = 10
	_moves.lunge_meters = 0.5
	_moves.lunge_degrees = 20.0
	_moves.windup_meters = 0.3
	_moves.hit_ticks = 10
	_moves.knock_meters = 0.4
	_moves.squash = 0.2
	_moves.die_ticks = 20
	_moves.step_degrees = 30.0
	_moves.raised_degrees = Vector2(0, 120)
	_moves.struck_degrees = Vector2(0, -30)
	_moves.flail_degrees = 60.0


func test_a_body_that_does_nothing_stands_upright() -> void:
	assert_that(_moves.pose(BodyMoment.new())).is_equal(Transform3D.IDENTITY)


func test_a_walking_body_rises_in_the_middle_of_a_step() -> void:
	var moment := BodyMoment.new()
	moment.walking = true
	moment.walked = 0.5

	assert_float(_moves.pose(moment).origin.y).is_equal_approx(0.2, 0.001)


func test_an_attack_lunges_toward_the_target_and_comes_back() -> void:
	var moment := BodyMoment.new()
	moment.toward = Vector3.RIGHT
	moment.attack_age = 0

	assert_float(_moves.pose(moment).origin.x).is_equal_approx(0.5, 0.001)
	assert_float(_moves.pose(moment).basis.y.x).is_greater(0.0)
	moment.attack_age = 10
	assert_that(_moves.pose(moment)).is_equal(Transform3D.IDENTITY)


func test_a_body_that_prepares_draws_back() -> void:
	var moment := BodyMoment.new()
	moment.toward = Vector3.RIGHT
	moment.wind_up = 1.0

	assert_float(_moves.pose(moment).origin.x).is_equal_approx(-0.3, 0.001)


func test_a_hit_is_strongest_on_its_own_tick() -> void:
	var moment := BodyMoment.new()
	moment.away = Vector3.LEFT
	moment.hit_age = 0
	var first := _moves.pose(moment)
	moment.hit_age = 5

	assert_float(first.origin.x).is_equal_approx(-0.4, 0.001)
	assert_float(first.basis.y.length()).is_less(1.0)
	assert_float(_moves.pose(moment).origin.x).is_greater(first.origin.x)


func test_a_dying_body_falls_away_until_it_lies_flat() -> void:
	var moment := BodyMoment.new()
	moment.away = Vector3.RIGHT
	moment.death_age = 10
	var half := _moves.pose(moment).basis.y.normalized()
	moment.death_age = 20
	var flat := _moves.pose(moment).basis.y.normalized()

	assert_float(half.x).is_between(0.1, 0.9)
	assert_float(flat.x).is_equal_approx(1.0, 0.001)


func test_a_turned_body_still_lunges_toward_the_target() -> void:
	var moment := BodyMoment.new()
	moment.facing = PI / 2
	moment.toward = Vector3.RIGHT
	moment.attack_age = 0

	var pose := _moves.pose(moment)

	assert_float(pose.origin.x).is_equal_approx(0.5, 0.001)
	assert_float(pose.basis.y.x).is_greater(0.0)
	# At a quarter turn the front, -Z, is at -X.
	assert_float((-pose.basis.z).x).is_less(-0.9)


func test_the_limbs_of_a_body_that_does_nothing_hang_as_in_its_scene() -> void:
	for limb: BodyMoves.Limb in BodyMoves.Limb.values():
		assert_that(_moves.limb(limb, BodyMoment.new())).is_equal(Basis.IDENTITY)


func test_the_legs_step_in_turn_and_each_arm_goes_against_its_leg() -> void:
	var moment := BodyMoment.new()
	moment.walking = true
	moment.walked = 0.5

	var right := _forward(BodyMoves.Limb.LEG_RIGHT, moment)

	assert_float(right).is_greater(0.1)
	assert_float(_forward(BodyMoves.Limb.LEG_LEFT, moment)).is_equal_approx(-right, 0.001)
	assert_float(_forward(BodyMoves.Limb.ARM_RIGHT, moment)).is_less(0.0)
	assert_float(_forward(BodyMoves.Limb.ARM_LEFT, moment)).is_greater(0.0)


func test_the_weapon_rises_while_preparing_and_comes_down_from_there() -> void:
	var moment := BodyMoment.new()
	moment.wind_up = 1.0
	var raised := _moves.limb(BodyMoves.Limb.ARM_RIGHT, moment)
	moment.wind_up = 0.0
	moment.attack_age = 0
	var starts := _moves.limb(BodyMoves.Limb.ARM_RIGHT, moment)
	moment.attack_age = 3

	assert_float(raised.get_euler().x).is_not_equal(0.0)
	assert_that(starts).is_equal(raised)
	# Three ticks are the part of the attack in which it comes down.
	assert_float(_forward(BodyMoves.Limb.ARM_RIGHT, moment)).is_less(0.0)
	moment.attack_age = 10
	assert_that(_moves.limb(BodyMoves.Limb.ARM_RIGHT, moment)).is_equal(Basis.IDENTITY)


func test_the_arms_fly_out_when_hit_and_stay_out_when_dead() -> void:
	var hit := BodyMoment.new()
	hit.hit_age = 0
	var dead := BodyMoment.new()
	dead.death_age = 20

	for moment: BodyMoment in [hit, dead]:
		assert_float(_outward(BodyMoves.Limb.ARM_RIGHT, moment)).is_greater(0.5)
		assert_float(_outward(BodyMoves.Limb.ARM_LEFT, moment)).is_less(-0.5)


## How far forward the end of a limb that hangs down gets.
func _forward(limb: BodyMoves.Limb, moment: BodyMoment) -> float:
	return -(_moves.limb(limb, moment) * Vector3.DOWN).z


func _outward(limb: BodyMoves.Limb, moment: BodyMoment) -> float:
	return (_moves.limb(limb, moment) * Vector3.DOWN).x
