extends GdUnitTestSuite
## The bar above a hurt enemy: when it shows, where it is and how big.

const SCENE := "res://tests/scenes/health_bars.tscn"
## Ids in the scene, from left to right.
const UNHURT := 1
const HURT := 2

var _scene: Node3D
var _world: World


func before_test() -> void:
	_scene = auto_free(load(SCENE).instantiate())
	add_child(_scene)
	_world = _scene.get_node("World")


func _enemy(id: int) -> Enemy:
	return _scene.get_node("Enemy%d" % id)


func _bar(enemy: Enemy) -> Control:
	return enemy.get_node("HealthBar/Bar")


func _fill(enemy: Enemy) -> float:
	var fill: Control = _bar(enemy).get_node("Inside/Fill")
	return fill.anchor_right


func test_only_a_hurt_enemy_has_a_bar() -> void:
	assert_bool(_bar(_enemy(UNHURT)).visible).is_false()
	assert_bool(_bar(_enemy(HURT)).visible).is_true()


func test_the_bar_appears_at_the_first_hit_and_goes_at_death() -> void:
	var enemy := _enemy(UNHURT)
	var health := _world.simulation.actor(UNHURT).health

	health.apply_damage(15)
	enemy.refresh()
	assert_bool(_bar(enemy).visible).is_true()
	assert_float(_fill(enemy)).is_equal_approx(0.5, 0.001)

	health.apply_damage(15)
	enemy.refresh()
	assert_bool(_bar(enemy).visible).is_false()


func test_an_enemy_with_one_health_left_still_shows_some_fill() -> void:
	var enemy := _enemy(HURT)
	var health := _world.simulation.actor(HURT).health

	health.apply_damage(health.current - 1)
	enemy.refresh()

	var fill: Control = _bar(enemy).get_node("Inside/Fill")
	assert_float(fill.size.x).is_greater(0.5)


func test_a_body_still_on_the_screen_after_death_has_no_bar() -> void:
	var enemy := _enemy(HURT)
	_world.simulation.actor(HURT).health.apply_damage(1000)
	enemy.refresh()
	enemy.show()

	await await_idle_frame()

	assert_bool(_bar(enemy).visible).is_false()


func test_the_bar_follows_its_enemy_above_it() -> void:
	var enemy := _enemy(HURT)
	var camera: Camera3D = _scene.get_node("IsoCamera")

	_world.send(SimCommand.teleport(HURT, Vector2(3, 2)))
	_world.step()
	await await_idle_frame()
	await await_idle_frame()

	var centre := _bar(enemy).position + _bar(enemy).size / 2
	var above: Vector3 = enemy.get_node("HealthBar").global_position
	assert_float(above.y).is_greater(1.6)
	assert_vector(centre).is_equal_approx(camera.unproject_position(above), Vector2.ONE)


func test_the_bar_keeps_its_size_at_any_zoom() -> void:
	var bar := _bar(_enemy(HURT))
	var camera: IsoCamera = _scene.get_node("IsoCamera")
	var size := bar.size

	camera.min_view *= 3.0
	await await_idle_frame()

	assert_vector(bar.size).is_equal(size)
	assert_vector(bar.scale).is_equal(Vector2.ONE)


func test_an_enemy_added_by_a_developer_command_has_a_bar() -> void:
	_world.simulation.allows_developer = true
	var bodies: AddedBodies = auto_free(AddedBodies.new())
	bodies.world = _world
	_scene.add_child(bodies)
	_world.send(SimCommand.add_actor(load("res://features/enemy/enemy.tres"), Vector2.ZERO))
	_world.step()
	bodies.refresh()
	var added: Enemy = bodies.get_child(0)

	_world.simulation.actor(added.actor_id).health.apply_damage(1)
	added.refresh()

	assert_bool(_bar(added).visible).is_true()


func test_every_kind_of_enemy_has_a_bar() -> void:
	for kind: String in ["enemy/enemy", "brute/brute", "archer/archer"]:
		var stats: ActorStats = load("res://features/%s.tres" % kind)
		var id := _world.simulation.add_actor(stats, Vector2.ZERO)
		_world.simulation.actor(id).health.apply_damage(1)

		var body := Enemy.add_to(_scene, _world, id)

		assert_bool(_bar(body).visible).override_failure_message(kind).is_true()


func test_the_bar_changes_nothing_and_takes_no_tap() -> void:
	# Or the world would tick by itself while a frame goes by.
	_world.paused = true
	var before := StateHash.of(_world.simulation)

	_enemy(HURT).refresh()
	await await_idle_frame()

	assert_str(StateHash.of(_world.simulation)).is_equal(before)
	var parts := _bar(_enemy(HURT)).find_children("*", "Control", true, false)
	parts.append(_bar(_enemy(HURT)))
	for each: Control in parts:
		assert_int(each.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
