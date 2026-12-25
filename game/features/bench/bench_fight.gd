class_name BenchFight
extends RefCounted
## The work that `task bench` measures: actors that attack each other in a ring and do not die, in a
## fixed room with a fixed seed. It uses only the simulation.

const SEED := 70
const ROOM := Rect2(-20, -20, 40, 40)
## The actors that are also measured on a floor with walls: 60 by 60 tiles with a block of
## `BLOCK` tiles a side every `SPACING`.
const WALLED_SIZE := 50
const WALLED_ROOM := Rect2(-30, -30, 60, 60)
const SPACING := 10
const BLOCK := 4


static func create(size: int, walled: bool = false) -> Simulation:
	var room := WALLED_ROOM if walled else ROOM
	var simulation := Simulation.new(SEED, room)
	if walled:
		simulation.floor_map = _blocks()
	var stats := _stats()
	for index in size:
		var x := simulation.rng.range_float(room.position.x, room.end.x)
		var y := simulation.rng.range_float(room.position.y, room.end.y)
		var id := simulation.add_actor(stats, Vector2(x, y))
		simulation.actor(id).invincible = true
	for id in range(1, size + 1):
		if walled:
			_order_attack(simulation.actor(id), id % size + 1)
		else:
			simulation.hunt(id, id % size + 1)
	return simulation


## One repetition: the time of every tick in microseconds, and the final state hash.
static func measure(size: int, ticks: int, walled: bool = false) -> Dictionary:
	var simulation := create(size, walled)
	var times := PackedFloat64Array()
	times.resize(ticks)
	for tick in ticks:
		var start := Time.get_ticks_usec()
		simulation.step()
		times[tick] = Time.get_ticks_usec() - start
	return {"times": times, "hash": StateHash.of(simulation)}


## A hunter would not notice its prey through a wall, and would stand idle.
static func _order_attack(attacker: SimActor, target_id: int) -> void:
	attacker.order = SimActor.Order.ATTACK
	attacker.order_target = target_id


static func _blocks() -> FloorMap:
	var rows := PackedStringArray()
	for y in int(WALLED_ROOM.size.y):
		var row := ""
		for x in int(WALLED_ROOM.size.x):
			var in_block := x % SPACING >= SPACING - BLOCK and y % SPACING >= SPACING - BLOCK
			row += FloorMap.WALL if in_block else FloorMap.FLOOR
		rows.append(row)
	return FloorMap.new(Vector2i(WALLED_ROOM.position), rows)


static func _stats() -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = 3.0
	# By name, so that a base version without bodies still runs.
	stats.set("body_radius", 0.4)
	stats.max_health = 100
	# Farther than the room without walls is wide, so that no hunter ever stands idle.
	stats.detection = 100.0
	stats.attack = AttackStats.new()
	stats.attack.damage = 1
	stats.attack.reach = 1.5
	stats.attack.cooldown_ticks = 30
	return stats
