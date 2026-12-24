class_name Robot
extends RefCounted
## Draws a random fight, and the commands a careless player could send in it. Actor 1 is the hero:
## the others hunt it or stand still.

const HERO := 1
## The chance per tick of one command.
const COMMAND_CHANCE := 0.1
## Meters that a start or a destination can be outside of the room.
const OUTSIDE := 5.0

var _rng: Rng


func _init(rng: Rng) -> void:
	_rng = rng


func fight(seed_value: int) -> Simulation:
	var size := Vector2(_rng.range_float(2, 20), _rng.range_float(2, 20))
	var simulation := Simulation.new(seed_value, Rect2(-size / 2, size))
	for index in _rng.range_int(2, 6):
		simulation.add_actor(_stats(), _point(simulation.bounds))
	for each: SimActor in simulation.actors():
		if each.id != HERO and _rng.range_int(0, 4) > 0:
			simulation.hunt(each.id, HERO)
	return simulation


## Valid and strange ones: unknown actors and targets, the actor itself, the dead, points outside.
func commands(simulation: Simulation) -> Array[SimCommand]:
	if _rng.range_float(0, 1) > COMMAND_CHANCE:
		return []
	var last := simulation.actors().size() + 1
	# Half of the commands are for the hero, so that fights end.
	var actor := HERO if _rng.range_int(0, 1) == 0 else _rng.range_int(-1, last)
	if _rng.range_int(0, 2) == 0:
		return [SimCommand.move(actor, _point(simulation.bounds))]
	return [SimCommand.attack(actor, _rng.range_int(-1, last))]


func _point(room: Rect2) -> Vector2:
	var area := room.grow(OUTSIDE)
	var x := _rng.range_float(area.position.x, area.end.x)
	return Vector2(x, _rng.range_float(area.position.y, area.end.y))


func _stats() -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = _rng.range_float(0, 8)
	stats.max_health = _rng.range_int(1, 60)
	stats.detection = _rng.range_float(0, 20)
	stats.attack = AttackStats.new()
	stats.attack.damage = _rng.range_int(0, 20)
	stats.attack.reach = _rng.range_float(0, 3)
	stats.attack.cooldown_ticks = _rng.range_int(0, 60)
	return stats
