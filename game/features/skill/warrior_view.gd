class_name WarriorView
extends Node3D
## The looks of the parry and the earthquake: the guard in front of the hero, the flash of a
## parried hit, the ground that breaks and the weak that fly. It only draws.

const STEEL := Color(0.6, 0.85, 1.0, 0.6)
const FLASH := Color(1.0, 0.9, 0.5, 0.8)
const EARTH := Color(0.55, 0.38, 0.2, 0.8)
## Ticks that a flash and a broken ground stay in view, and that a thrown body flies.
const FLASH_TICKS := 18
const QUAKE_TICKS := 36
const FLIGHT_TICKS := 30
const RUBBLE := 14
## Meters.
const HEIGHT := 0.08
const THROWN_HEIGHT := 3.0

var world: World

## Each effect: its `node`, the tick it `began`, how long it `lasts` and how it `moves`, called
## with the node and the part of its time that is over.
var _effects: Array[Dictionary] = []


func _process(_delta: float) -> void:
	if world:
		refresh()


func show_events(events: Array[SimEvent]) -> void:
	for event: SimEvent in events:
		if event.kind == SimEvent.Kind.GUARD:
			_guard(world.simulation.actor(event.actor))
		elif event.kind == SimEvent.Kind.PARRY:
			var hero := world.simulation.actor(event.actor)
			_ring(hero.position, hero.guard.skill.stun_reach, FLASH, FLASH_TICKS)
		elif event.kind == SimEvent.Kind.QUAKE:
			_quake(world.simulation.actor(event.actor), events)


func refresh() -> void:
	for effect: Dictionary in _effects.duplicate():
		var done: float = float(world.clock() - effect["began"]) / effect["lasts"]
		var node: MeshInstance3D = effect["node"]
		if done >= 1.0:
			_effects.erase(effect)
			node.queue_free()
		else:
			effect["moves"].call(node, done)


## How many effects are in view.
func shown() -> int:
	return _effects.size()


func clear() -> void:
	NodePool.free_all(_effects.map(func(each: Dictionary) -> Node: return each["node"]))
	_effects.clear()


## A half disc toward where it faces, that stays with the hero.
func _guard(hero: SimActor) -> void:
	var node := _add(ArcView.sector(1.3, 180), STEEL, hero.guard.skill.guard_ticks)
	node.basis = Basis.looking_at(Vector3(hero.guard.way.x, 0, hero.guard.way.y))
	_effects.back()["moves"] = func(shield: MeshInstance3D, _done: float) -> void:
		shield.position = Vector3(hero.position.x, 1.0, hero.position.y)


## A ring that grows to `radius` and fades.
func _ring(at: Vector2, radius: float, color: Color, ticks: int) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 1.0
	var node := _add(torus, color, ticks)
	node.position = Vector3(at.x, HEIGHT, at.y)
	_effects.back()["moves"] = func(ring: MeshInstance3D, done: float) -> void:
		var size := radius * minf(done * 2.0, 1.0)
		ring.scale = Vector3(size, 0.3, size)
		ring.transparency = done


func _quake(hero: SimActor, events: Array[SimEvent]) -> void:
	var skill := hero.stats.command("earthquake") as QuakeSkill
	var reach := hero.reach(skill.attack)
	_ring(hero.position, reach, EARTH, QUAKE_TICKS)
	_ring(hero.position, reach * 0.6, EARTH, QUAKE_TICKS)
	for piece in RUBBLE:
		var way := Vector2.from_angle(TAU * piece / RUBBLE)
		var from := hero.position + way * reach * (0.35 + 0.4 * (piece % 2))
		_throw(from, from + way * 0.5, 0.25, 1.0)
	for event: SimEvent in events:
		var target := world.simulation.actor(event.target)
		if event.kind != SimEvent.Kind.HIT or event.actor != hero.id:
			continue
		if target.stats.max_health <= skill.attack.push_health:
			var away := hero.position.direction_to(target.position)
			_throw(target.position, target.position + away * 2.0, 0.5, THROWN_HEIGHT)


## A block that flies in an arc, turns and fades.
func _throw(from: Vector2, to: Vector2, size: float, height: float) -> void:
	var block := BoxMesh.new()
	block.size = Vector3.ONE * size
	_add(block, EARTH, FLIGHT_TICKS)
	_effects.back()["moves"] = func(node: MeshInstance3D, done: float) -> void:
		var at := from.lerp(to, done)
		node.position = Vector3(at.x, size + 4.0 * height * done * (1.0 - done), at.y)
		node.rotation = Vector3(done * TAU, done * PI, 0)
		node.transparency = done * done


func _add(mesh: Mesh, color: Color, ticks: int) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	add_child(node)
	var still := func(_node: MeshInstance3D, _done: float) -> void: pass
	_effects.append({"node": node, "began": world.clock(), "lasts": ticks, "moves": still})
	return node
