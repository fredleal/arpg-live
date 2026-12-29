class_name ElementSigns
extends Node2D
## What the elements have left on each living actor: its mark in a badge over its head, with a bar
## that runs out and blinks before the end, and what lasts on its body. It only draws the state.

## Ticks before the end of a mark that it blinks, and the ticks of one blink.
const ENDING_TICKS := 60
const BLINK_TICKS := 10
## Meters above the floor.
const HEAD_HEIGHT := 2.0
const BODY_HEIGHT := 1.0
const FEET_HEIGHT := 0.3
## In screen units.
const BADGE := 38.0
const ABOVE_BAR := 30.0
const MARKS: Array[ElementIcons.Icon] = [
	ElementIcons.Icon.DROP, ElementIcons.Icon.BOLT, ElementIcons.Icon.FLAME
]
## Water, lightning and fire. Their icons tell them apart, not their warmth.
const MARK_COLORS: Array[Color] = [Color(0.45, 0.75, 1), Color(0.92, 0.95, 1), HeroColors.VIOLET]
const ICE := Color(0.7, 0.95, 1)
const STARS := HeroColors.WARRIOR
const BLINDED := Color(0.85, 0.85, 0.95)
const FIRE := HeroColors.VIOLET

var world: World


func _ready() -> void:
	# After the camera has moved, as the health bars.
	process_priority = 1
	# Painted while the scene loads, not at the first mark of a fight.
	ElementIcons.atlas()


func _process(_delta: float) -> void:
	queue_redraw()


## Its mark first, then what lasts on it.
static func icons_of(simulation: Simulation, actor: SimActor) -> Array[ElementIcons.Icon]:
	var state := actor.elements
	var tick := simulation.tick_count
	var found: Array[ElementIcons.Icon] = []
	if tick < state.mark_until:
		found.append(MARKS[state.mark - 1])
	if tick < state.frozen_until:
		found.append(ElementIcons.Icon.SNOWFLAKE)
	if tick < state.shocked_until:
		found.append(ElementIcons.Icon.STAR)
	if tick < state.blind_until:
		found.append(ElementIcons.Icon.BLIND)
	if tick < state.burn_until:
		found.append(ElementIcons.Icon.EMBERS)
	return found


static func is_ending(simulation: Simulation, actor: SimActor) -> bool:
	var left := actor.elements.mark_until - simulation.tick_count
	return left > 0 and left <= ENDING_TICKS


func _draw() -> void:
	var simulation := world.simulation if world else null
	if simulation == null:
		return
	if get_viewport().get_camera_3d() == null:
		return
	for actor: SimActor in simulation.actors():
		if actor.health.is_dead():
			continue
		for icon in icons_of(simulation, actor):
			_draw_sign(actor, icon)


func _draw_sign(actor: SimActor, icon: ElementIcons.Icon) -> void:
	match icon:
		ElementIcons.Icon.SNOWFLAKE:
			var body := _over(actor, BODY_HEIGHT)
			ElementIcons.draw(self, ElementIcons.Icon.ICE, body, 76, ICE)
			ElementIcons.draw(self, icon, body + Vector2(-30, -22), 30, ICE)
		ElementIcons.Icon.STAR:
			for star in 3:
				var turn := world.clock() * 0.12 + star * TAU / 3
				var aside := Vector2(cos(turn) * 30, sin(turn) * 10)
				ElementIcons.draw(self, icon, _over(actor, HEAD_HEIGHT) + aside, 22, STARS)
		ElementIcons.Icon.BLIND:
			ElementIcons.draw(self, icon, _over(actor, BODY_HEIGHT) + Vector2(30, -20), 34, BLINDED)
		ElementIcons.Icon.EMBERS:
			var flicker := 1.0 + 0.15 * sin(world.clock() * 0.5 + actor.id)
			ElementIcons.draw(self, icon, _over(actor, FEET_HEIGHT), 48 * flicker, FIRE)
		_:
			_draw_mark(actor, icon)


func _draw_mark(actor: SimActor, icon: ElementIcons.Icon) -> void:
	var simulation := world.simulation
	var ending := is_ending(simulation, actor)
	@warning_ignore("integer_division")
	if ending and (world.clock() / BLINK_TICKS) % 2 == 1:
		return
	var at := _over(actor, HEAD_HEIGHT) + Vector2(0, -ABOVE_BAR)
	var color := MARK_COLORS[actor.elements.mark - 1]
	ElementIcons.draw(self, ElementIcons.Icon.BADGE, at, BADGE * 1.35, color)
	ElementIcons.draw(self, icon, at, BADGE * 0.75, color)
	var left := float(actor.elements.mark_until - simulation.tick_count)
	var share := clampf(left / simulation.reactions.mark_ticks, 0.0, 1.0)
	var start := at + Vector2(-BADGE / 2, -BADGE * 0.75)
	ElementIcons.line(self, start, start + Vector2(BADGE * share, 0), 7, color)


func _over(actor: SimActor, height: float) -> Vector2:
	var at := Vector3(actor.position.x, height, actor.position.y)
	return get_viewport().get_camera_3d().unproject_position(at)
