extends "res://features/dungeon/dungeon_game.gd"
## A common room of the second floor (#347): a crowd around the hero, with the threats behind. The
## scene pauses once the warrior has begun to cut into them. Tap to go on.

const SEED := 3
const FLOOR := 2
## Ticks of the fight that are shown.
const TICKS := 75


func _ready() -> void:
	super()
	start(SEED, FLOOR)
	var room := _common_room()
	_world.allows_developer = true
	_world.send(SimCommand.invincible(_hero_id, true))
	var middle := Vector2(_descent.simulation.floor_map.origin) + room.get_center()
	_world.send(SimCommand.teleport(_hero_id, middle))
	_world.step()
	_world.send(SimCommand.attack(_hero_id, _nearest_enemy().id))
	for tick in TICKS:
		_world.step()
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false


## The first common room of the walk from the start.
func _common_room() -> Rect2:
	var rules := _descent.rules.rules()
	var dungeon := _descent.rules.dungeon()
	var roles := RoomPlan.roles(rules, dungeon)
	for room: int in roles:
		if roles[room] == RoomPlan.Role.COMMON:
			return Rect2(dungeon.rooms[room])
	return Rect2(dungeon.rooms[0])


func _nearest_enemy() -> SimActor:
	var hero := _world.simulation.actor(_hero_id)
	var targets := _world.simulation.targets_of(_hero_id)
	var nearest := targets[0]
	for each: SimActor in targets:
		var distance := hero.position.distance_squared_to(each.position)
		if distance < hero.position.distance_squared_to(nearest.position):
			nearest = each
	return nearest
