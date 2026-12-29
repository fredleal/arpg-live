class_name MagicView
extends Node3D
## Draws the magic of a ranged weapon: bolts in the air, where they burst, and the circle of a
## spell being cast. All of it is outlines and points, so that none looks like the filled discs,
## lanes and arrows of the enemies, also without color. It only draws.

## Ticks that a burst stays in view.
const SHOWN_TICKS := 12
## Meters above the floor.
const HEIGHT := 0.06
const BOLT_HEIGHT := 0.9
const BOLT_COLOR := Color(0.65, 0.5, 1.0)
## Meters around that a bolt lights.
const BOLT_LIGHT := 1.2

var world: World

var _bolts: Array[Node3D] = []
var _circles: Array[Node3D] = []
## Each with `node` and `tick`, when it began.
var _bursts: Array[Dictionary] = []


func _process(_delta: float) -> void:
	if world:
		refresh()


## The bursts and the spells that landed in the tick that just ended.
func show_events(events: Array[SimEvent]) -> void:
	for event: SimEvent in events:
		var actor := world.simulation.actor(event.actor)
		if event.kind == SimEvent.Kind.BURST:
			_burst(event.at, event.radius, BOLT_COLOR)
		elif event.kind == SimEvent.Kind.BLOW and SpellRules.is_spell(actor.stats.blow):
			var used := actor.stats.blow
			_burst(actor.blow_at, used.burst_radius, _color(used))


func refresh() -> void:
	_show_bolts()
	_show_circles()
	for each: Dictionary in _bursts.duplicate():
		var left := 1.0 - float(world.clock() - each["tick"]) / SHOWN_TICKS
		if left <= 0.0:
			each["node"].queue_free()
			_bursts.erase(each)


## How many bolts, spell circles and bursts are in view.
func shown() -> Vector3i:
	var visible_of := func(nodes: Array[Node3D]) -> int:
		return nodes.filter(func(node: Node3D) -> bool: return node.visible).size()
	return Vector3i(visible_of.call(_bolts), visible_of.call(_circles), _bursts.size())


func clear() -> void:
	NodePool.free_all(_bolts + _circles)
	_bolts.clear()
	_circles.clear()
	for each: Dictionary in _bursts:
		each["node"].queue_free()
	_bursts.clear()


func _show_bolts() -> void:
	var count := 0
	for arrow: Arrow in world.simulation.arrows:
		if arrow.attack.burst_radius <= 0.0:
			continue
		if count == _bolts.size():
			_bolts.append(_bolt())
		_bolts[count].position = Vector3(arrow.position.x, BOLT_HEIGHT, arrow.position.y)
		_bolts[count].show()
		count += 1
	for index in range(count, _bolts.size()):
		_bolts[index].hide()


## The outer ring is where it lands, and the inner one closes on the middle until it does.
func _show_circles() -> void:
	var count := 0
	var tick := world.simulation.tick_count
	for actor: SimActor in world.simulation.near.living:
		var used := actor.stats.blow
		if actor.blow_strike == 0 or not SpellRules.is_spell(used):
			continue
		if count == _circles.size():
			_circles.append(_circle(_color(used)))
		var node := _circles[count]
		node.position = Vector3(actor.blow_at.x, HEIGHT, actor.blow_at.y)
		node.scale = Vector3(used.burst_radius, 1, used.burst_radius)
		var left := float(actor.blow_strike - tick) / maxi(used.prepare_ticks, 1)
		var inner := clampf(left, 0.05, 1.0)
		(node.get_child(0) as Node3D).scale = Vector3(inner, 1, inner)
		node.show()
		count += 1
	for index in range(count, _circles.size()):
		_circles[index].hide()


## Eight points around the place of a burst, as far as it hurts.
func _burst(at: Vector2, radius: float, color: Color) -> void:
	var node := Node3D.new()
	node.position = Vector3(at.x, HEIGHT, at.y)
	node.scale = Vector3(radius, 1, radius)
	var material := _material(color)
	for index in 8:
		var ray := _box(Vector3(0.05, 0.02, 0.45), material)
		ray.basis = Basis(Vector3.UP, TAU * index / 8.0)
		ray.position = ray.basis * Vector3(0, 0, -0.75)
		node.add_child(ray)
	# The node is scaled to the radius of the burst.
	node.add_child(LightPool.under(color, 1.4))
	add_child(node)
	_bursts.append({"node": node, "tick": world.clock()})


## A diamond with a flat ring around it.
func _bolt() -> Node3D:
	var material := _material(BOLT_COLOR)
	var diamond := SphereMesh.new()
	diamond.radius = 0.18
	diamond.height = 0.36
	diamond.radial_segments = 4
	diamond.rings = 1
	var node := _mesh(diamond, material)
	node.add_child(_ring(0.26, 0.31, material))
	var pool := LightPool.under(BOLT_COLOR, BOLT_LIGHT)
	pool.position.y = HEIGHT - BOLT_HEIGHT
	node.add_child(pool)
	add_child(node)
	return node


## Of radius 1: a ring at the edge and a square standing on a corner. Its first child closes in.
func _circle(color: Color) -> Node3D:
	var material := _material(color)
	var node := Node3D.new()
	node.add_child(_ring(0.9, 1.0, material))
	node.add_child(_ring(0.95, 1.0, material))
	for index in 4:
		var side := _box(Vector3(1.34, 0.02, 0.05), material)
		side.basis = Basis(Vector3.UP, TAU * (index / 4.0 + 0.125))
		side.position = side.basis * Vector3(0, 0, 0.67)
		node.add_child(side)
	add_child(node)
	return node


static func _color(used: AttackStats) -> Color:
	if used.element == ElementState.Element.NONE:
		return BOLT_COLOR
	return ElementSigns.MARK_COLORS[used.element - 1]


static func _ring(inner: float, outer: float, material: Material) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	return _mesh(ring, material)


static func _box(size: Vector3, material: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(box, material)


static func _mesh(mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	return node


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
