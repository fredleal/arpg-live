extends GdUnitTestSuite
## The boss on the screen: its own look, a warning for each attack, and the change when enraged.

const SCENE := "res://tests/scenes/boss.tscn"
const TURNED := "res://tests/scenes/boss_turned.tscn"


func test_the_scene_opens_paused_while_the_boss_warns_of_its_arrows() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	await get_tree().process_frame

	assert_bool(world.paused).is_true()
	var lanes: VolleyWarning = _boss(scene).get_node("VolleyWarning")
	assert_int(lanes.lanes()).is_equal(8)
	# Both sides of each lane, in one draw.
	var edges: MultiMeshInstance3D = lanes.get_node("Edge")
	assert_int(edges.multimesh.instance_count).is_equal(16)
	assert_bool(_boss(scene).get_node("PrepareWarning").visible).is_false()
	assert_bool(_boss(scene).get_node("EnrageLook").visible).is_false()


func test_the_slam_has_the_round_warning_and_not_the_lanes() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	var actor := world.simulation.actor(2)
	actor.attack = actor.stats.attack
	actor.strike_tick = world.simulation.tick_count + 30

	_boss(scene).refresh()

	assert_bool(_boss(scene).get_node("PrepareWarning").visible).is_true()
	assert_bool(_boss(scene).get_node("VolleyWarning").visible).is_false()


func test_below_half_of_its_health_the_boss_changes_its_look() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	var health := world.simulation.actor(2).health
	health.apply_damage(health.maximum / 2 + 1)

	_boss(scene).refresh()

	assert_bool(_boss(scene).get_node("EnrageLook").visible).is_true()
	var body: MeshInstance3D = _boss(scene).get_node("Pose/Body")
	assert_object(body.material_override).is_not_null()


func test_the_turned_scene_opens_paused_while_the_boss_warns_of_its_ring() -> void:
	var scene: Node3D = auto_free(load(TURNED).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	await get_tree().process_frame

	var boss := world.simulation.actor(2)
	assert_bool(world.paused).is_true()
	assert_float(boss.attack.inner_reach).is_greater(0.0)
	assert_bool(_boss(scene).get_node("RingWarning").visible).is_true()
	var edges := _boss(scene).get_node("RingWarning").find_children("Edge*", "", true, false)
	assert_int(edges.size()).is_equal(2)
	assert_bool(_boss(scene).get_node("PrepareWarning").visible).is_false()
	assert_bool(_boss(scene).get_node("ChangeLook").visible).is_false()


func test_the_turned_scene_leaves_time_to_walk_into_the_ring() -> void:
	var scene: Node3D = auto_free(load(TURNED).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	var hero := world.simulation.actor(1)
	var boss := world.simulation.actor(2)
	var health := hero.health.current
	var next_to := boss.position + boss.position.direction_to(hero.position) * 1.5

	world.simulation.step([SimCommand.move(hero.id, next_to)])
	while boss.preparing != 0:
		world.simulation.step()

	assert_int(hero.health.current).is_equal(health)


func test_while_it_changes_the_boss_is_inside_a_shield() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	world.simulation.actor(2).changed_until = world.simulation.tick_count + 30

	_boss(scene).refresh()

	assert_bool(_boss(scene).get_node("ChangeLook").visible).is_true()


func _boss(scene: Node) -> Enemy:
	var enemies := scene.find_children("*", "Node3D", false, false).filter(_is_enemy)
	return enemies[0]


func _is_enemy(node: Node) -> bool:
	return node is Enemy
