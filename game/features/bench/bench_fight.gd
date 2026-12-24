class_name BenchFight
extends RefCounted
## The work that `task bench` measures: actors that hunt each other in a ring and do not die, in a
## fixed room with a fixed seed. It uses only the simulation.

const SEED := 70
const ROOM := Rect2(-20, -20, 40, 40)


static func create(size: int) -> Simulation:
	var simulation := Simulation.new(SEED, ROOM)
	var stats := _stats()
	for index in size:
		var x := simulation.rng.range_float(ROOM.position.x, ROOM.end.x)
		var y := simulation.rng.range_float(ROOM.position.y, ROOM.end.y)
		var id := simulation.add_actor(stats, Vector2(x, y))
		simulation.actor(id).invincible = true
	for id in range(1, size + 1):
		simulation.hunt(id, id % size + 1)
	return simulation


## One repetition: the time of every tick in microseconds, and the final state hash.
static func measure(size: int, ticks: int) -> Dictionary:
	var simulation := create(size)
	var times := PackedFloat64Array()
	times.resize(ticks)
	for tick in ticks:
		var start := Time.get_ticks_usec()
		simulation.step()
		times[tick] = Time.get_ticks_usec() - start
	return {"times": times, "hash": StateHash.of(simulation)}


static func _stats() -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = 3.0
	stats.max_health = 100
	# Farther than the room is wide, so that no hunter ever stands idle.
	stats.detection = 100.0
	stats.attack = AttackStats.new()
	stats.attack.damage = 1
	stats.attack.reach = 1.5
	stats.attack.cooldown_ticks = 30
	return stats
