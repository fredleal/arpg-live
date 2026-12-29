class_name ReactionBursts
extends Node2D
## The moment of each reaction: its own shape, whom a jump reached, how far steam and an explosion
## got, and its short name. This one node draws all of them from a fixed set of records that are
## used again. It goes by the clock of the world, so it looks the same in a replay.

## With more at the same time, the oldest goes.
const MOST := 64
const TICKS := 45
const HEIGHT := 1.0
## In screen units.
const NAME_SIZE := 30
const OUTLINE := 10
const NAME_WIDTH := 240.0
const RISE := 30.0
const SHAPE := 56.0
const LOOKS: Array[ElementIcons.Icon] = [
	ElementIcons.Icon.SNOWFLAKE,
	ElementIcons.Icon.BOLT,
	ElementIcons.Icon.CLOUDS,
	ElementIcons.Icon.STAR,
	ElementIcons.Icon.SPIKES,
	ElementIcons.Icon.EMBERS,
]
## By `Reaction.Effect`.
const COLORS: Array[Color] = [
	Color(0.7, 0.95, 1),
	Color(0.55, 0.85, 1),
	Color(0.9, 0.9, 0.95),
	Color(0.92, 0.95, 1),
	Color(0.72, 0.65, 0.98),
	Color(0.62, 0.55, 0.98),
]


class Burst:
	extends RefCounted

	var effect: Reaction.Effect
	var key: String
	var at: Vector2
	var reach: float
	var reached: Array[Vector2] = []
	var born: int


var world: World

var _run: Simulation
var _records: Array[Burst] = []
var _shown: Array[Burst] = []
var _next := 0


func _ready() -> void:
	process_priority = 1
	for index in MOST:
		_records.append(Burst.new())


func _process(_delta: float) -> void:
	_forget_old_run()
	if not _shown.is_empty():
		_drop_old()
		queue_redraw()


func follow(of_world: World) -> void:
	world = of_world
	_run = world.simulation
	world.ticked.connect(add)


static func look(effect: Reaction.Effect) -> ElementIcons.Icon:
	return LOOKS[effect]


func add(events: Array[SimEvent]) -> void:
	_forget_old_run()
	for index in events.size():
		if events[index].kind == SimEvent.Kind.REACTION:
			_add(events, index)


## Those on the screen now, the oldest first.
func shown() -> Array[Burst]:
	_drop_old()
	return _shown


func clear() -> void:
	_shown.clear()
	queue_redraw()


func _add(events: Array[SimEvent], index: int) -> void:
	var event := events[index]
	var burst := _records[_next]
	_next = (_next + 1) % MOST
	_shown.erase(burst)
	burst.effect = event.reaction.effect
	burst.key = "REACTION_" + event.reaction.effect_name().to_upper()
	burst.at = _run.actor(event.target).position
	burst.reach = event.reaction.reach
	burst.born = world.clock()
	burst.reached.clear()
	if burst.effect == Reaction.Effect.JUMP:
		_find_reached(burst, events, index)
	_shown.append(burst)


## The hits that follow the reaction of the same striker, as far as it reaches.
func _find_reached(burst: Burst, events: Array[SimEvent], index: int) -> void:
	var striker := events[index].actor
	for event: SimEvent in events.slice(index + 1):
		if event.kind == SimEvent.Kind.REACTION:
			return
		if event.kind != SimEvent.Kind.HIT or event.actor != striker:
			continue
		var at := _run.actor(event.target).position
		if (
			event.target != events[index].target
			and AttackRules.is_in_reach(burst.at, at, burst.reach)
		):
			burst.reached.append(at)


func _drop_old() -> void:
	while not _shown.is_empty() and world.clock() - _shown[0].born >= TICKS:
		_shown.pop_front()
		queue_redraw()


func _forget_old_run() -> void:
	if world and _run != world.simulation:
		_run = world.simulation
		clear()


## Shapes first and then all the names: Godot draws things of one kind in one go.
func _draw() -> void:
	if get_viewport().get_camera_3d() == null:
		return
	for burst in _shown:
		_draw_shape(burst)
	var size := roundi(NAME_SIZE * (TextSize.SCALE if TextSize.is_large() else 1.0))
	for edge: bool in [true, false]:
		for burst in _shown:
			_draw_name(burst, size, edge)


func _draw_shape(burst: Burst) -> void:
	var share := clampf(float(world.clock() - burst.born) / TICKS, 0.0, 1.0)
	var color := COLORS[burst.effect]
	color.a = minf(2.0 - 2.0 * share, 1.0)
	var at := _over(burst.at)
	match burst.effect:
		Reaction.Effect.JUMP:
			for to in burst.reached:
				_draw_jump(at, _over(to), color)
		Reaction.Effect.BLIND, Reaction.Effect.EXPLODE:
			ElementIcons.on_floor(self, ElementIcons.Icon.RING, burst.at, burst.reach, color)
			ElementIcons.on_floor(self, look(burst.effect), burst.at, burst.reach, color)
			return
	ElementIcons.draw(self, look(burst.effect), at, SHAPE * (1.0 + share * 0.4), color)


## A zigzag to the one reached, and a bolt on it.
func _draw_jump(from: Vector2, to: Vector2, color: Color) -> void:
	var aside := (to - from).orthogonal().normalized() * 14
	var first := from.lerp(to, 0.33) + aside
	var second := from.lerp(to, 0.66) - aside
	for part: Array in [[from, first], [first, second], [second, to]]:
		ElementIcons.line(self, part[0], part[1], 8, color)
	ElementIcons.draw(self, ElementIcons.Icon.BOLT, to, SHAPE / 2, color)


func _draw_name(burst: Burst, size: int, edge: bool) -> void:
	var share := clampf(float(world.clock() - burst.born) / TICKS, 0.0, 1.0)
	var at := _over(burst.at) + Vector2(-NAME_WIDTH / 2, SHAPE - RISE * share)
	var color := ElementIcons.DARK if edge else COLORS[burst.effect]
	color.a = minf(2.0 - 2.0 * share, 1.0)
	var font := ThemeDB.fallback_font
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	if edge:
		draw_string_outline(font, at, tr(burst.key), middle, NAME_WIDTH, size, OUTLINE, color)
	else:
		draw_string(font, at, tr(burst.key), middle, NAME_WIDTH, size, color)


func _over(on_floor: Vector2) -> Vector2:
	var at := Vector3(on_floor.x, HEIGHT, on_floor.y)
	return get_viewport().get_camera_3d().unproject_position(at)
