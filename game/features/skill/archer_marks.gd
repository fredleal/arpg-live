class_name ArcherMarks
extends Node3D
## Shows the skills of the archer on the floor: the closing ring of a snare for as long as it
## holds, the dust of a leap, the flash of a fan, and the arrows of a rain falling on its area. It
## goes by the clock of the world, so a replay shows the same. It only draws.

## The hero is the first actor of every run.
const HERO_ID := 1
## Ticks the dust of a leap and the flash of a fan stay, and the snare when its hold is unknown.
const FLASH_TICKS := 20
const HEIGHT := 0.07
const SNARE := Color(0.55, 0.85, 0.35, 0.75)
const DUST := Color(0.85, 0.75, 0.55, 0.7)
const TWANG := Color(1.0, 0.95, 0.7, 0.7)
const RAIN := Color(0.95, 0.55, 0.25, 0.35)
## Arrows drawn over a rain, how high they come from, and the ticks each takes to the floor.
const DROPS := 24
const FALL_HEIGHT := 5.0
const FALL_TICKS := 24

var world: World

## The mark of each kind, made on its first use, so that other fights draw as they did.
var _rings: Dictionary[SimEvent.Kind, MeshInstance3D] = {}
var _since: Dictionary[SimEvent.Kind, int] = {}
var _lasts: Dictionary[SimEvent.Kind, int] = {}
var _area: MeshInstance3D
var _arrows: Array[MeshInstance3D] = []


func _process(_delta: float) -> void:
	if world:
		refresh()


func show_events(events: Array[SimEvent]) -> void:
	var hero := world.simulation.actor(HERO_ID)
	for event: SimEvent in events:
		if event.actor != HERO_ID:
			continue
		if event.kind == SimEvent.Kind.SNARE:
			var trap := _skill(hero, "snare") as SnareSkill
			var held := FLASH_TICKS if trap == null else trap.hold_ticks
			_start(event.kind, event.at, 3.0 if trap == null else trap.radius, SNARE, held)
		elif event.kind == SimEvent.Kind.LEAP:
			_start(event.kind, hero.position, 1.0, DUST, FLASH_TICKS)
		elif event.kind == SimEvent.Kind.VOLLEY:
			_start(event.kind, hero.position + event.at, 0.8, TWANG, FLASH_TICKS)


func refresh() -> void:
	for kind: SimEvent.Kind in _rings:
		var age := world.clock() - _since[kind]
		_rings[kind].visible = age < _lasts[kind]
		# A trap closes on its centre, and the others spread.
		var share := float(age) / _lasts[kind]
		var size := 1.0 - share * 0.7 if kind == SimEvent.Kind.SNARE else 0.5 + share
		_rings[kind].scale = Vector3(size, 1.0, size)
	_show_rain()


func clear() -> void:
	# The next run starts its clock again, so that an old mark would come back: they go for good.
	NodePool.free_all(_rings.values())
	_rings.clear()
	_since.clear()
	_lasts.clear()


func _skill(hero: SimActor, title: String) -> CommandAbility:
	return hero.stats.command(title)


func _start(kind: SimEvent.Kind, at: Vector2, radius: float, color: Color, ticks: int) -> void:
	if not _rings.has(kind):
		var torus := TorusMesh.new()
		torus.inner_radius = 0.85
		torus.outer_radius = 1.0
		_rings[kind] = _made(torus, color)
	(_rings[kind].mesh as TorusMesh).outer_radius = radius
	(_rings[kind].mesh as TorusMesh).inner_radius = radius * 0.85
	_rings[kind].position = Vector3(at.x, HEIGHT, at.y)
	_since[kind] = world.clock()
	_lasts[kind] = ticks


func _show_rain() -> void:
	var hero := world.simulation.actor(HERO_ID)
	var rain: Rain = null if hero == null else hero.rain
	if rain == null and _area == null:
		return
	if _area == null:
		_make_rain()
	_area.visible = rain != null
	for index in _arrows.size():
		_arrows[index].visible = rain != null
		if rain != null:
			_place_drop(index, rain)
	if rain != null:
		_area.position = Vector3(rain.at.x, HEIGHT, rain.at.y)
		_area.scale = Vector3(rain.skill.radius, 1.0, rain.skill.radius)


func _make_rain() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.02
	_area = _made(disc, RAIN)
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.05, 0.7, 0.05)
	for index in DROPS:
		_arrows.append(_made(shaft, TWANG))


## Spread over the area by the golden angle, each at its own moment of the fall.
func _place_drop(index: int, rain: Rain) -> void:
	var out := sqrt((index + 0.5) / DROPS) * rain.skill.radius
	var at := rain.at + Vector2.from_angle(index * 2.39996) * out
	var age := (world.clock() + index * 7) % FALL_TICKS
	var height := FALL_HEIGHT * (1.0 - float(age) / FALL_TICKS)
	_arrows[index].position = Vector3(at.x, height, at.y)


func _made(mesh: Mesh, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	add_child(node)
	return node
