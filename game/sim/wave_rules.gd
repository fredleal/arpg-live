class_name WaveRules
extends RefCounted
## Rooms that shut behind the hero and send waves of enemies until all are dead (ADR 0049).


## One tick of every room, after the actors have acted.
static func step(simulation: Simulation) -> void:
	var hero := simulation.actor(Outcome.HERO)
	if hero == null or simulation.floor_map == null:
		return
	for arena: Arena in simulation.waves.arenas:
		if arena.stage == Arena.Stage.WAITING:
			_shut(simulation, arena, hero)
		if arena.stage == Arena.Stage.SHUT:
			_run(simulation, arena, hero)


static func _shut(simulation: Simulation, arena: Arena, hero: SimActor) -> void:
	var inside := Rect2(arena.area).grow(-arena.plan.margin)
	if hero.health.is_dead() or not inside.has_point(hero.position):
		return
	if not DoorRules.are_clear(simulation, arena.area):
		return
	arena.doors = DoorRules.around(simulation.floor_map, arena.area)
	DoorRules.set_tiles(simulation, arena.doors, FloorMap.WALL)
	arena.stage = Arena.Stage.SHUT
	arena.next_wave_tick = simulation.tick_count


static func _run(simulation: Simulation, arena: Arena, hero: SimActor) -> void:
	var alive := _alive(simulation, arena)
	var over := alive.is_empty() and arena.queue.is_empty() and arena.warnings.is_empty()
	if over and arena.next_wave_tick == 0:
		if arena.wave == arena.plan.waves.size():
			DoorRules.set_tiles(simulation, arena.doors, FloorMap.FLOOR)
			arena.stage = Arena.Stage.CLEARED
			return
		arena.next_wave_tick = simulation.tick_count + arena.plan.pause_ticks
		PowerUpRules.wave_over(simulation)
	if arena.next_wave_tick != 0 and simulation.tick_count >= arena.next_wave_tick:
		arena.queue = arena.plan.waves[arena.wave].enemies.duplicate()
		arena.wave += 1
		arena.next_wave_tick = 0
	_land(simulation, arena, hero)
	_warn(simulation, arena, hero)
	for each: SimActor in _alive(simulation, arena):
		_send_after(each, hero)


static func _alive(simulation: Simulation, arena: Arena) -> Array[SimActor]:
	var alive: Array[SimActor] = []
	for id: int in arena.arrived:
		if not simulation.actor(id).health.is_dead():
			alive.append(simulation.actor(id))
	return alive


## Puts a warning down for each enemy that is queued, as far as the limit allows.
static func _warn(simulation: Simulation, arena: Arena, hero: SimActor) -> void:
	if not simulation.is_on_beat():
		return
	var taken := _alive(simulation, arena).size() + arena.warnings.size()
	while not arena.queue.is_empty() and taken < arena.plan.max_alive:
		var at: Variant = _place(simulation, arena, hero)
		if at == null:
			return
		var due := simulation.tick_count + arena.plan.warning_ticks
		arena.warnings.append({"at": at, "due": due, "stats": arena.queue.pop_front()})
		taken += 1


## The middle of a floor tile of the room that is far enough from the hero, drawn from `Rng`, or
## null when there is none.
static func _place(simulation: Simulation, arena: Arena, hero: SimActor) -> Variant:
	var places: Array[Vector2] = []
	for y in range(arena.area.position.y, arena.area.end.y):
		for x in range(arena.area.position.x, arena.area.end.x):
			var at := Vector2(x, y) + Vector2.ONE / 2
			var far := at.distance_to(hero.position) >= arena.plan.min_distance
			if far and simulation.floor_map.is_floor(at):
				places.append(at)
	if places.is_empty():
		return null
	return places[simulation.rng.range_int(0, places.size() - 1)]


## Lets the enemies whose time has come arrive. One whose place the hero has come near, or that
## has no room, is warned of again, somewhere else.
static func _land(simulation: Simulation, arena: Arena, hero: SimActor) -> void:
	var waiting: Array[Dictionary] = []
	for warning: Dictionary in arena.warnings:
		# One that is due off the beat waits for it: it may have to be laid again.
		if warning["due"] > simulation.tick_count or not simulation.is_on_beat():
			waiting.append(warning)
		elif not _arrive(simulation, arena, hero, warning):
			var at: Variant = _place(simulation, arena, hero)
			if at == null:
				arena.queue.push_front(warning["stats"])
				continue
			var due := simulation.tick_count + arena.plan.warning_ticks
			waiting.append({"at": at, "due": due, "stats": warning["stats"]})
	arena.warnings = waiting


static func _arrive(
	simulation: Simulation, arena: Arena, hero: SimActor, warning: Dictionary
) -> bool:
	var stats: ActorStats = warning["stats"]
	# A body beside another one is moved, maybe toward the hero: find out where before it arrives.
	var probe := SimActor.new(0, stats, warning["at"])
	var spot := PlaceRules.place(simulation, probe, probe.position)
	var near := spot.distance_to(hero.position) < arena.plan.min_distance
	if near or not Rect2(arena.area).has_point(spot):
		return false
	var id := ArrivalRules.arrive(simulation, stats, spot, Outcome.HERO)
	if id != 0:
		arena.arrived.append(id)
	return id != 0


## One that has lost sight of the hero, or never had it, goes to where the hero is, so that no wave
## lasts because an enemy stands still.
static func _send_after(enemy: SimActor, hero: SimActor) -> void:
	if enemy.memory == SimActor.Memory.NONE and enemy.order == SimActor.Order.NONE:
		enemy.memory = SimActor.Memory.SEEKS
		enemy.seen_at = hero.position
