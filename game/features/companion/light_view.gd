class_name LightView
extends Node3D
## Draws the burst of light (`LightRules`): a golden flash that grows from the hero to as far as it
## reaches, with rays, and its name above. It goes by the clock of the world, as a replay does.

## Ticks it is seen.
const TICKS := 48
## Ticks it takes to grow to its full size.
const GROW := 12
const RAYS := 12
const COLOR := Color(1.0, 0.86, 0.35)

var world: World

var _born := -TICKS
var _reach := 0.0
var _run: Simulation
var _flash := Node3D.new()
var _name := Label3D.new()
var _material := StandardMaterial3D.new()


func _ready() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_build()
	_name.text = "REACTION_LIGHT"
	_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name.no_depth_test = true
	_name.font_size = 96
	_name.pixel_size = 0.012
	_name.outline_size = 24
	_name.modulate = COLOR
	add_child(_flash)
	add_child(_name)
	visible = false


func _process(_delta: float) -> void:
	if world == null:
		return
	var age := world.clock() - _born
	visible = world.simulation == _run and age >= 0 and age < TICKS
	if not visible:
		return
	var size := _reach * minf(float(age + 1) / GROW, 1.0)
	_flash.scale = Vector3(size, 1.0, size)
	var left := 1.0 - float(age) / TICKS
	_material.albedo_color = Color(COLOR, minf(2.0 * left, 1.0))
	_name.position.y = 5.2 + 0.8 * (1.0 - left)


func show_events(events: Array[SimEvent]) -> void:
	for event: SimEvent in events:
		if event.kind != SimEvent.Kind.LIGHT:
			continue
		_run = world.simulation
		_born = world.clock()
		_reach = (_run.companion.stats as CompanionStats).burst_reach
		var at := _run.actor(event.actor).position
		position = Vector3(at.x, 0.0, at.y)


## A ring and rays of a radius of 1, which are scaled to the reach.
func _build() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.0
	_add(ring, Vector3(0, 0.15, 0), 0.0)
	for ray in RAYS:
		var box := BoxMesh.new()
		box.size = Vector3(0.05, 0.05, 0.6)
		var turn := ray * TAU / RAYS
		var out := Vector3(sin(turn), 0.0, cos(turn)) * 0.55
		_add(box, out + Vector3(0, 0.6, 0), turn)


func _add(mesh: Mesh, at: Vector3, turn: float) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material
	part.position = at
	part.rotation.y = turn
	_flash.add_child(part)
