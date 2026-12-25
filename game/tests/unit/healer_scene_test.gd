extends GdUnitTestSuite
## The healer on the screen: its own look, a beam to the one it heals, and what the heal gave.

const SCENE := "res://tests/scenes/healer.tscn"
const STATS: ActorStats = preload("res://features/healer/healer.tres")
const BRUTE := 2
const HEALER := 3


func test_the_scene_opens_paused_with_a_beam_to_the_hurt_brute() -> void:
	var scene := _open()
	var world: World = scene.get_node("World")
	await get_tree().process_frame

	assert_bool(world.paused).is_true()
	assert_int(world.simulation.actor(HEALER).preparing).is_equal(BRUTE)
	var beam: HealBeam = _body(scene).get_node("HealBeam")
	assert_bool(beam.visible).is_true()
	var way := world.simulation.actor(BRUTE).position - world.simulation.actor(HEALER).position
	var lane: Node3D = beam.get_node("Area")
	assert_vector(lane.position).is_equal_approx(
		Vector3(way.x / 2, HealBeam.AREA_HEIGHT, way.y / 2), Vector3.ONE * 0.001
	)
	assert_float(lane.basis.get_scale().z).is_equal_approx(way.length(), 0.001)


func test_the_heal_shows_what_it_gave_and_ends_the_beam() -> void:
	var scene := _open()
	var world: World = scene.get_node("World")
	var effects: Node = scene.get_node("CombatEffects")
	var is_mark := func(node: Node) -> bool: return node is HealedMark
	while world.simulation.actor(HEALER).preparing != 0:
		assert_array(effects.get_children().filter(is_mark)).is_empty()
		world.step()
	_body(scene).refresh()

	var marks := effects.get_children().filter(is_mark)
	assert_int(marks.size()).is_equal(1)
	assert_str((marks[0] as HealedMark).text).starts_with("+")
	assert_bool((_body(scene).get_node("HealBeam") as Node3D).visible).is_false()
	await await_millis(int(HealedMark.SECONDS * 1000) + 300)
	assert_array(effects.get_children().filter(is_mark)).is_empty()


func test_a_healer_in_a_copied_run_keeps_its_heal() -> void:
	var data := ActorData.write(STATS, Vector2.ZERO, 0)
	var check := DataCheck.new()

	var read := ActorData.read_stats(data, "actor", check)

	assert_array(check.errors).is_empty()
	assert_dict(ActorData.write(read, Vector2.ZERO, 0)).is_equal(data)
	assert_int(read.heal.healing).is_equal(STATS.heal.healing)


func _open() -> Node3D:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	return scene


func _body(scene: Node) -> Enemy:
	var is_healer := func(node: Node) -> bool: return node is Enemy and node.actor_id == HEALER
	return scene.find_children("*", "Node3D", false, false).filter(is_healer)[0]
