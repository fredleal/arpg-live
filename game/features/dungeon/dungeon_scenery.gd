class_name DungeonScenery
extends RefCounted
## Sets the torches and the exit of the dungeon game to the run that is drawn.


## The bodies glow, so that they stand out also far from a torch. A run of another scene has no
## rooms here, and so it may get few torches or none.
static func light(
	torches: TorchView, map: FloorMap, rules: DungeonRules, seed_value: int, bodies: Array[Node]
) -> void:
	var rooms := DungeonGenerator.generate(rules, seed_value).rooms
	var places: Array[Vector3] = []
	if map:
		places = TorchPlan.of(map, rooms, seed_value)
	torches.show_torches(places)
	for each: Node in bodies:
		Glow.on(each)


## A run without an exit, such as one of another scene, gets no marker.
static func exit(marker: ExitMarker, minimap: Minimap, simulation: Simulation) -> void:
	marker.hide()
	minimap.exit = Vector2.INF
	if simulation.exit_radius > 0:
		marker.show_at(simulation.exit_point)
		minimap.exit = simulation.exit_point
