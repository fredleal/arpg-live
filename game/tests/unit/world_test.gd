extends GdUnitTestSuite


class Probe:
	extends Node

	var calls: Array

	func _init(probe_name: String, shared_calls: Array, simulated := true) -> void:
		name = probe_name
		calls = shared_calls
		if simulated:
			add_to_group(World.SIMULATED_GROUP)

	func tick() -> void:
		calls.append(String(name))


func test_physics_runs_at_60_ticks_per_second() -> void:
	assert_int(Engine.physics_ticks_per_second).is_equal(60)


func test_60_steps_tick_each_simulated_node_60_times() -> void:
	var calls := []
	var world: World = auto_free(World.new())
	world.add_child(Probe.new("A", calls))

	for i in 60:
		world.step()

	assert_int(world.tick_count).is_equal(60)
	assert_int(calls.count("A")).is_equal(60)


func test_ticks_descendants_in_scene_tree_order() -> void:
	var calls := []
	var world: World = auto_free(World.new())
	var first := Probe.new("First", calls)
	var plain := Probe.new("NotSimulated", calls, false)
	first.add_child(Probe.new("FirstChild", calls))
	plain.add_child(Probe.new("Nested", calls))
	world.add_child(first)
	world.add_child(plain)
	world.add_child(Probe.new("Last", calls))

	world.step()

	assert_array(calls).contains_exactly(["First", "FirstChild", "Nested", "Last"])


func test_does_not_tick_nodes_outside_the_world() -> void:
	var calls := []
	var world: World = auto_free(World.new())
	var outsider: Probe = auto_free(Probe.new("Outsider", calls))
	add_child(outsider)
	add_child(world)

	world.step()

	assert_array(calls).is_empty()


func test_a_node_removed_during_a_tick_is_not_ticked() -> void:
	var calls := []
	var world: World = auto_free(World.new())
	var victim := Probe.new("Victim", calls)
	var remover := Remover.new("Remover", calls)
	remover.victim = victim
	world.add_child(remover)
	world.add_child(victim)

	world.step()

	assert_array(calls).contains_exactly(["Remover"])


func test_each_physics_frame_advances_one_tick() -> void:
	var world: World = auto_free(World.new())
	add_child(world)
	await get_tree().physics_frame
	var before := world.tick_count

	for i in 5:
		await get_tree().physics_frame

	assert_int(world.tick_count - before).is_equal(5)


class Remover:
	extends Probe

	var victim: Node

	func tick() -> void:
		super()
		if is_instance_valid(victim):
			victim.free()
