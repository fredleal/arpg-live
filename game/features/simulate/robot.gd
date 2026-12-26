class_name Robot
extends RefCounted
## Draws a random fight, and the commands a careless player could send in it. Actor 1 is the hero:
## the others hunt it or stand still. Fights of even seeds are on a floor with walls.

const HERO := 1
## The chance per tick of one command.
const COMMAND_CHANCE := 0.1
## Meters that a start or a destination can be outside of the room.
const OUTSIDE := 5.0
## The chance of each tile of a floor to be a wall.
const WALL_CHANCE := 0.25

var _rng: Rng


func _init(rng: Rng) -> void:
	_rng = rng


func fight(seed_value: int) -> Simulation:
	var simulation := _walled(seed_value) if seed_value % 2 == 0 else _open(seed_value)
	for index in _rng.range_int(2, 6):
		var stats := _stats()
		# The hero is the first: it has no kind.
		if index > 0:
			RandomKinds.draw(stats, _rng)
		simulation.add_actor(stats, _point(simulation.bounds))
	RandomKinds.keep_bosses_in(simulation, _rng)
	for each: SimActor in simulation.actors():
		if each.id != HERO and _rng.range_int(0, 4) > 0:
			simulation.hunt(each.id, HERO)
	return simulation


func _open(seed_value: int) -> Simulation:
	var size := Vector2(_rng.range_float(2, 20), _rng.range_float(2, 20))
	return Simulation.new(seed_value, Rect2(-size / 2, size))


## A room of whole tiles with random walls, and always some floor.
func _walled(seed_value: int) -> Simulation:
	var size := Vector2i(_rng.range_int(2, 20), _rng.range_int(2, 20))
	var corner := -size / 2
	var simulation := Simulation.new(seed_value, Rect2(corner, size))
	var rows := PackedStringArray()
	for y in size.y:
		var row := ""
		for x in size.x:
			var wall := _rng.range_float(0, 1) < WALL_CHANCE
			row += FloorMap.WALL if wall else FloorMap.FLOOR
		rows.append(row)
	var free := _rng.range_int(0, size.y - 1)
	rows[free] = FloorMap.FLOOR + rows[free].substr(1)
	simulation.floor_map = FloorMap.new(corner, rows)
	simulation.floor_map.open_corner_gaps()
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
	# Half of the attacks hit at once, the others are prepared first.
	stats.attack.prepare_ticks = _rng.range_int(0, 1) * _rng.range_int(1, 60)
	# Half of the actors have a body.
	stats.body_radius = _rng.range_int(0, 1) * _rng.range_float(0.1, 0.5)
	return stats
