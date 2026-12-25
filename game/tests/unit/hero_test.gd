extends GdUnitTestSuite

const HERO := "res://features/hero/hero.tscn"
const MARKER := "res://features/hero/destination_marker.tscn"
const STATS: ActorStats = preload("res://features/hero/hero.tres")

var _world: World
var _id: int


func before_test() -> void:
	_world = auto_free(World.new())
	_world.start(Rect2(-8, -8, 16, 16))
	_id = _world.simulation.add_actor(STATS, Vector2(1, 2))


func test_the_stats_let_the_hero_live_and_walk() -> void:
	assert_float(STATS.speed).is_greater(0.0)
	assert_int(STATS.max_health).is_greater(0)


func test_the_drawing_copies_the_position_of_its_actor() -> void:
	var hero := _hero()

	hero.refresh()

	assert_vector(hero.position).is_equal(Vector3(1, 0, 2))


func test_the_drawing_faces_where_it_walks() -> void:
	var hero := _hero()
	hero.refresh()

	for direction: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		_world.send(SimCommand.move(_id, _world.simulation.actor(_id).position + direction))
		_world.step()
		hero.refresh()

		var front := -hero.basis.z
		assert_vector(front).is_equal_approx(
			Vector3(direction.x, 0, direction.y), Vector3.ONE * 0.001
		)


func test_the_drawing_keeps_facing_when_it_stands() -> void:
	var hero := _hero()
	hero.refresh()
	_world.send(SimCommand.move(_id, Vector2(1.01, 2)))
	_world.step()
	hero.refresh()

	_world.step()
	hero.refresh()

	assert_vector(-hero.basis.z).is_equal_approx(Vector3.RIGHT, Vector3.ONE * 0.001)


func test_the_worn_weapon_is_in_the_hand() -> void:
	var hero := _hero()
	var arm: MeshInstance3D = hero.get_node("Pose/ArmRight")
	assert_object(arm.mesh).is_same(hero.stick_arm)

	_world.simulation.actor(_id).wear(load("res://features/loot/rusty_sword.tres"))
	hero.refresh()

	assert_object(arm.mesh).is_same(hero.sword_arm)


func test_the_marker_shows_the_destination_only_while_walking() -> void:
	var marker: DestinationMarker = auto_free(load(MARKER).instantiate())
	marker.follow(_world, _id)
	marker.refresh()
	assert_bool(marker.visible).is_false()

	_world.send(SimCommand.move(_id, Vector2(100, 2)))
	_world.step()
	marker.refresh()

	assert_bool(marker.visible).is_true()
	assert_float(marker.position.x).is_equal_approx(8.0, 0.001)
	assert_float(marker.position.z).is_equal_approx(2.0, 0.001)


func _hero() -> Hero:
	var hero: Hero = auto_free(load(HERO).instantiate())
	hero.follow(_world, _id)
	return hero
