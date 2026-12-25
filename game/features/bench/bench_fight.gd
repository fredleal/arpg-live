class_name BenchFight
extends RefCounted
## The work that `task bench` measures: actors that attack each other in a ring and do not die, in a
## fixed room with a fixed seed. It uses only the simulation.

## `SHUT` is the walled floor with the prey of all in the closed part.
enum Floor { OPEN, WALLED, SHUT }

const SEED := 70
const ROOM := Rect2(-20, -20, 40, 40)
## The actors that are also measured on a floor with walls: 60 by 60 tiles with a block of
## `BLOCK` tiles a side every `SPACING`.
const WALLED_SIZE := 50
const WALLED_ROOM := Rect2(-30, -30, 60, 60)
const SPACING := 10
const BLOCK := 4
## The tiles of the walled floor, from the first to the last on both axes, that are a ring of wall
## around a closed part. It stays clear of the blocks.
const SHUT_FROM := 31
const SHUT_TO := 34


static func create(size: int, kind: Floor = Floor.OPEN) -> Simulation:
	var room := ROOM if kind == Floor.OPEN else WALLED_ROOM
	var simulation := Simulation.new(SEED, room)
	if kind != Floor.OPEN:
		simulation.floor_map = _blocks(kind == Floor.SHUT)
	var stats := _stats()
	for index in size:
		var x := simulation.rng.range_float(room.position.x, room.end.x)
		var y := simulation.rng.range_float(room.position.y, room.end.y)
		var id := simulation.add_actor(stats, Vector2(x, y))
		simulation.actor(id).invincible = true
	_set_against_each_other(simulation, size, kind)
	return simulation


## One repetition: the time of every tick in microseconds, and the final state hash.
static func measure(size: int, ticks: int, kind: Floor = Floor.OPEN) -> Dictionary:
	var simulation := create(size, kind)
	var times := PackedFloat64Array()
	times.resize(ticks)
	for tick in ticks:
		var start := Time.get_ticks_usec()
		simulation.step()
		times[tick] = Time.get_ticks_usec() - start
	return {"times": times, "hash": StateHash.of(simulation)}


## A ring on the open floor. In the shut case all go for the last actor, which is put in the closed
## part and stays there.
static func _set_against_each_other(simulation: Simulation, size: int, kind: Floor) -> void:
	if kind == Floor.SHUT:
		var middle := (SHUT_FROM + SHUT_TO + 1) / 2.0
		simulation.actor(size).position = WALLED_ROOM.position + Vector2(middle, middle)
		for id in range(1, size):
			_order_attack(simulation.actor(id), size)
		return
	for id in range(1, size + 1):
		if kind == Floor.WALLED:
			_order_attack(simulation.actor(id), id % size + 1)
		else:
			simulation.hunt(id, id % size + 1)


## A hunter would not notice its prey through a wall, and would stand idle.
static func _order_attack(attacker: SimActor, target_id: int) -> void:
	attacker.order = SimActor.Order.ATTACK
	attacker.order_target = target_id


static func _blocks(shut: bool) -> FloorMap:
	var rows := PackedStringArray()
	for y in int(WALLED_ROOM.size.y):
		var row := ""
		for x in int(WALLED_ROOM.size.x):
			var in_block := x % SPACING >= SPACING - BLOCK and y % SPACING >= SPACING - BLOCK
			var in_ring := shut and _on_ring(x, y)
			row += FloorMap.WALL if in_block or in_ring else FloorMap.FLOOR
		rows.append(row)
	return FloorMap.new(Vector2i(WALLED_ROOM.position), rows)


static func _on_ring(x: int, y: int) -> bool:
	var inside := mini(x, y) >= SHUT_FROM and maxi(x, y) <= SHUT_TO
	return inside and (mini(x, y) == SHUT_FROM or maxi(x, y) == SHUT_TO)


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
