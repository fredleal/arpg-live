extends "res://features/trial/trial_game.gd"
## The companion prototype at one moment, for a picture of it, with the lightning robot: the start,
## a group, a room with walls inside or the room that shuts. The hero is put there, and the robot
## of the prototype plays a moment. It opens paused: tap to go on.

enum Moment { START, GROUP, PILLARS, SHUT }

## Meters from the nearest enemy of the group at which the hero is put.
const NEAR := 5.0

@export var moment := Moment.GROUP


func _ready() -> void:
	hints_path = ""
	super()
	_play("robot", ElementState.Element.WATER)
	var world: World = _run.get_node("World")
	if moment != Moment.START:
		_put_hero(world.simulation)
	var robot := TrialRobot.new(world.simulation.seed_value)
	var ticks: int = {Moment.START: 1, Moment.SHUT: 150}.get(moment, 40)
	for tick in ticks:
		for command: SimCommand in robot.commands(world.simulation):
			world.send(command)
		world.step()
	world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if _run != null and AnyPress.is_new(event):
		(_run.get_node("World") as World).paused = false


func _put_hero(simulation: Simulation) -> void:
	var hero := simulation.actor(Outcome.HERO)
	var at := _place(simulation)
	hero.position = at
	simulation.companion.position = at


func _place(simulation: Simulation) -> Vector2:
	var dungeon := TrialFloor.make(simulation.seed_value)
	var shut := TrialFloor.shut_room(dungeon)
	if moment == Moment.SHUT:
		return Vector2(dungeon.rooms[shut].get_center()) + Vector2.ONE / 2
	if moment == Moment.PILLARS:
		var pillared := func(room: int) -> bool: return _has_pillar(dungeon, dungeon.rooms[room])
		var room: int = range(1, dungeon.rooms.size()).filter(pillared)[0]
		return Vector2(dungeon.rooms[room].get_center()) + Vector2.ONE / 2
	return _beside_group(simulation, simulation.rewards.rooms[0])


## Whether a wall of one tile, with floor all around, is in the room.
func _has_pillar(dungeon: Dungeon, area: Rect2i) -> bool:
	for y in range(area.position.y + 1, area.end.y - 1):
		for x in range(area.position.x + 1, area.end.x - 1):
			var ring := [dungeon.rows[y - 1], dungeon.rows[y + 1]]
			var alone := ring.all(func(row: String) -> bool: return row.substr(x - 1, 3) == "...")
			if alone and dungeon.rows[y].substr(x - 1, 3) == ".#.":
				return true
	return false


## The floor point `NEAR` meters from the first enemy of the group that sees it.
func _beside_group(simulation: Simulation, group: PackedInt32Array) -> Vector2:
	var enemy := simulation.actor(group[0]).position
	for turn in 16:
		var at := enemy + Vector2.from_angle(turn * TAU / 16) * NEAR
		if simulation.floor_map.is_floor(at) and simulation.sees(at, enemy):
			return at
	return enemy
