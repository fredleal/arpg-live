class_name HeavyView
extends Node3D
## Shows the charged attack of the hero on the floor: a lane that fills while it is held, turns
## bright with an exclamation mark when it is ready, and outlines where it struck. It only draws.

## The hero is the first actor of every run.
const HERO_ID := 1
## Ticks the strike stays in view.
const SHOWN_TICKS := 9
## Meters above the floor.
const AREA_HEIGHT := 0.05
const FILL_HEIGHT := 0.08
const MARK_HEIGHT := 2.4
const HOLDING := Color(HeroColors.DEEP, 0.25)
const FILLING := Color(HeroColors.DEEP, 0.5)
const READY := Color(HeroColors.WARRIOR, 0.85)

var world: World
## Where the device aims while it holds, or zero: then the rules choose (`HeavyRules.aim`).
var toward := Vector2.ZERO

var _struck: SimEvent
var _struck_at: int

## Made on the first charge, so that a fight without one draws as it did.
var _area: MeshInstance3D
var _fill: MeshInstance3D
var _mark: Label3D
var _stroke: MeshInstance3D


func _process(_delta: float) -> void:
	if world:
		refresh()


func show_events(events: Array[SimEvent]) -> void:
	for event: SimEvent in events:
		if event.kind == SimEvent.Kind.HEAVY and event.actor == HERO_ID:
			_struck = event
			_struck_at = world.clock()


func refresh() -> void:
	var hero := world.simulation.actor(HERO_ID)
	var held := hero != null and HeavyRules.shown_share(hero, world.simulation.tick_count) > 0.0
	var flashing := _struck != null and world.clock() - _struck_at < SHOWN_TICKS
	if _area == null:
		if not held and not flashing:
			return
		_make()
	_area.visible = held
	_stroke.visible = flashing and not held
	_fill.visible = held
	_mark.visible = held and HeavyRules.is_full(world.simulation, hero)
	if held:
		_show_held(hero)
	elif flashing:
		_show_struck(hero)


func clear() -> void:
	_struck = null
	toward = Vector2.ZERO


func _show_held(hero: SimActor) -> void:
	var way := HeavyRules.aim(world.simulation, hero, toward)
	var full := HeavyRules.shown_share(hero, world.simulation.tick_count)
	_paint(_area, HOLDING)
	_paint(_fill, READY if _mark.visible else FILLING)
	_lay(_area, hero, way, 1.0, AREA_HEIGHT)
	_lay(_fill, hero, way, full, FILL_HEIGHT)
	_mark.position = Vector3(hero.position.x, MARK_HEIGHT, hero.position.y)


## The outline of the strike, which fades. The lane lies along its way, so it lends it its place.
func _show_struck(hero: SimActor) -> void:
	_lay(_area, hero, _struck.at, 1.0, AREA_HEIGHT)
	_area.visible = false
	var size := _area.scale * (_area.mesh as BoxMesh).size
	_stroke.mesh = ArcView.frame(size.x, size.z)
	_stroke.position = _area.position
	_stroke.basis = _area.basis.orthonormalized()
	FlatPart.fade(_stroke, READY.a * (1.0 - float(world.clock() - _struck_at) / SHOWN_TICKS))


## Along `way` from the hero, as wide as it hits and `share` of as far.
func _lay(lane: Node3D, hero: SimActor, way: Vector2, share: float, height: float) -> void:
	var used := hero.stats.heavy
	FloorLane.lay(lane, way * hero.reach(used) * share, height)
	# A bolt has no width of line: a thin one shows its way.
	lane.scale.x = maxf(used.line_width, 0.25)
	lane.position += Vector3(hero.position.x, 0, hero.position.y)


func _make() -> void:
	_area = _lane(HOLDING)
	_fill = _lane(FILLING)
	_mark = _exclamation()
	_stroke = FlatPart.of(null, READY, true)
	add_child(_stroke)


func _lane(color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3(1, 0.02, 1)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var node := MeshInstance3D.new()
	node.mesh = box
	node.material_override = material
	node.visible = false
	add_child(node)
	return node


func _paint(lane: MeshInstance3D, color: Color) -> void:
	(lane.material_override as StandardMaterial3D).albedo_color = color


func _exclamation() -> Label3D:
	var mark := Label3D.new()
	mark.text = "!"
	mark.font_size = 160
	mark.outline_size = 24
	mark.modulate = READY
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.visible = false
	add_child(mark)
	return mark
