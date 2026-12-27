class_name CompanionView
extends Node3D
## Draws the companion, its shots and the shield of the hero. It only draws. The companion hovers,
## unlike any enemy, and each kind has its own outline: a drop, a box with an antenna, or a cross.

## Meters above the floor.
const HEIGHT := 0.8
## So that its outline reads on a phone, while it stays much smaller than the hero.
const SIZE := 1.5
## Ticks that the line of a hit stays.
const SHOT_TICKS := 6
const COLOR := Color(0.55, 1.0, 0.9)

var _world: World
## Opening a situation or a new fight replaces the run of the world.
var _run: Simulation
var _body := Node3D.new()
var _ring: MeshInstance3D
var _light := LightView.new()
var _shown: CompanionStats
## Each line of a hit with the tick it goes away.
var _shots: Dictionary[Node3D, int] = {}
var _material := StandardMaterial3D.new()


func _ready() -> void:
	_material.albedo_color = COLOR
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.65
	_ring = _part(torus, Vector3.ZERO)
	_body.scale = Vector3.ONE * SIZE
	add_child(_body)
	add_child(_ring)
	add_child(_light)


func follow(world: World) -> void:
	_world = world
	_world.ticked.connect(_show_hits)
	_light.world = world
	_world.ticked.connect(_light.show_events)


func _process(_delta: float) -> void:
	if _world == null:
		return
	_forget_old_run()
	var companion := _world.simulation.companion
	_body.visible = companion != null
	_ring.visible = false
	_fade()
	if companion == null:
		return
	if companion.stats != _shown:
		_build(companion.stats as CompanionStats)
	_body.position = _at(companion.position, HEIGHT)
	var hero := _world.simulation.actor(Outcome.HERO)
	_ring.visible = hero.shield > 0 and not hero.health.is_dead()
	_ring.position = _at(hero.position, 0.1)


func _build(stats: CompanionStats) -> void:
	_shown = stats
	for part: Node in _body.get_children():
		part.queue_free()
	if stats.attack.healing > 0:
		_add(_box(Vector3(0.45, 0.14, 0.14)), Vector3.ZERO)
		_add(_box(Vector3(0.14, 0.45, 0.14)), Vector3.ZERO)
	elif stats.hits_all:
		_add(_box(Vector3(0.3, 0.3, 0.3)), Vector3.ZERO)
		_add(_box(Vector3(0.05, 0.3, 0.05)), Vector3(0, 0.3, 0))
		_add(_box(Vector3(0.14, 0.08, 0.14)), Vector3(0, 0.47, 0))
	else:
		var tip := CylinderMesh.new()
		tip.top_radius = 0.0
		tip.bottom_radius = 0.16
		tip.height = 0.3
		var round := SphereMesh.new()
		round.radius = 0.16
		round.height = 0.32
		_add(round, Vector3.ZERO)
		_add(tip, Vector3(0, 0.22, 0))


func _show_hits(events: Array[SimEvent]) -> void:
	_forget_old_run()
	var simulation := _world.simulation
	for event: SimEvent in events:
		if event.actor != CompanionRules.ID or simulation.companion == null:
			continue
		if event.kind == SimEvent.Kind.HIT or event.kind == SimEvent.Kind.HEAL:
			var from := simulation.companion.position
			_shoot(from, simulation.actor(event.target).position - from)


func _shoot(from: Vector2, way: Vector2) -> void:
	var line := Node3D.new()
	line.position = _at(from, 0.0)
	var lane := _part(_box(Vector3(0.06, 0.06, 1.0)), Vector3.ZERO)
	line.add_child(lane)
	add_child(line)
	FloorLane.lay(lane, way, HEIGHT)
	_shots[line] = _world.clock() + SHOT_TICKS


func _fade() -> void:
	for line: Node3D in _shots.keys():
		if _world.clock() >= _shots[line]:
			_shots.erase(line)
			line.queue_free()


## The clock of a new run starts over, so the lines of the old one would stay for long.
func _forget_old_run() -> void:
	if _run == _world.simulation:
		return
	_run = _world.simulation
	for line: Node3D in _shots:
		line.queue_free()
	_shots.clear()


func _add(mesh: Mesh, at: Vector3) -> void:
	_body.add_child(_part(mesh, at))


func _part(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material
	part.position = at
	return part


static func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


static func _at(on_floor: Vector2, height: float) -> Vector3:
	return Vector3(on_floor.x, height, on_floor.y)
