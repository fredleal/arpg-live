extends GdUnitTestSuite
## The charger on the screen: its own look, its lane while it aims and the stars while stunned.

const SCENE := "res://tests/scenes/charger.tscn"
const STATS: ActorStats = preload("res://features/charger/charger.tres")


func test_the_scene_opens_paused_with_the_lane_on_the_floor() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	await get_tree().process_frame

	assert_bool(world.paused).is_true()
	var charger := _charger(scene)
	assert_bool(charger.get_node("ChargeLane").visible).is_true()
	assert_bool(charger.get_node("StunMark").visible).is_false()


func test_the_stars_show_only_while_it_is_stunned() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	var charger := _charger(scene)
	var actor := world.simulation.actor(2)
	actor.preparing = 0
	actor.charge.phase = Charge.Phase.STUN
	actor.charge.stun_until = world.simulation.tick_count + 2

	charger.refresh()
	assert_bool(charger.get_node("StunMark").visible).is_true()
	assert_bool(charger.get_node("ChargeLane").visible).is_false()

	for tick in 2:
		world.step()
	charger.refresh()
	assert_bool(charger.get_node("StunMark").visible).is_false()


func test_a_charge_survives_a_copied_run() -> void:
	var check := DataCheck.new()

	var read := ActorData.read_stats(ActorData.write(STATS, Vector2.ZERO, 0), "actor", check)

	assert_array(check.errors).is_empty()
	assert_float(read.attack.charge_speed).is_equal(STATS.attack.charge_speed)
	assert_int(read.attack.stun_ticks).is_equal(STATS.attack.stun_ticks)


func test_a_charge_without_a_preparation_is_refused() -> void:
	var data := ActorData.write(STATS, Vector2.ZERO, 0)
	data["attack"]["prepare_ticks"] = 0
	var check := DataCheck.new()

	ActorData.read_stats(data, "actor", check)

	assert_array(check.errors).is_not_empty()


func test_it_faces_along_its_lane_while_it_aims_and_is_stunned() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	var charger := _charger(scene)
	charger.refresh()
	var actor := world.simulation.actor(2)
	var hero := world.simulation.actor(1)
	hero.position = actor.position + actor.aim.orthogonal() * 3.0

	for tick in 8:
		world.step()
		charger.refresh()
	var pose: BodyPose = charger.get_node("Pose")

	assert_vector(pose.looks()).is_equal_approx(actor.aim, Vector2(0.01, 0.01))


func test_the_lane_reaches_as_far_as_the_hit() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	var charger := _charger(scene)
	charger.refresh()
	var actor := world.simulation.actor(2)
	var beyond := ChargerRules.hit_distance(actor, world.simulation.actor(1))

	var area: Node3D = charger.get_node("ChargeLane/Area")

	var drawn := actor.position.distance_to(actor.charge.end) + beyond
	assert_float(area.basis.z.length()).is_equal_approx(drawn, 0.001)


func _charger(scene: Node) -> Enemy:
	var bodies := scene.find_children("*", "Node3D", false, false)
	return bodies.filter(func(node: Node) -> bool: return node is Enemy)[0]
