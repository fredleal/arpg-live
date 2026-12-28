class_name MageView
extends Node3D
## Draws what skills leave on the floor while it acts, also the place of the archer's rain, and a
## short flash where a skill of the mage struck. It only draws.

## Ticks that a flash stays in view.
const SHOWN_TICKS := 15
const HEIGHT := 0.04
const METEOR_HEIGHT := 8.0
## By `Zone.Kind`.
const ZONE_COLORS: Array[Color] = [
	Color(1.0, 0.45, 0.1, 0.45),
	Color(0.6, 0.9, 1.0, 0.4),
	Color(0.55, 0.3, 0.9, 0.4),
	Color(1.0, 0.8, 0.2, 0.3),
	Color(0.95, 0.55, 0.25, 0.35),
]
const WAVE_COLOR := Color(0.7, 0.95, 1.0, 0.6)
const BLINK_COLOR := Color(0.75, 0.6, 1.0, 0.7)
const IMPACT_COLOR := Color(1.0, 0.6, 0.2, 0.7)

var world: World

var _zones: Array[MeshInstance3D] = []
var _rocks: Array[MeshInstance3D] = []
## Each with `node` and `tick`, when it began.
var _flashes: Array[Dictionary] = []


func _process(_delta: float) -> void:
	if world:
		refresh()


func show_events(events: Array[SimEvent]) -> void:
	for event: SimEvent in events:
		if event.kind != SimEvent.Kind.SPELL:
			continue
		var at := Vector3(event.at.x, HEIGHT, event.at.y)
		if event.target == SimEvent.Spell.WAVE:
			_wave(world.simulation.actor(event.actor), event.at)
		elif event.target == SimEvent.Spell.BLINK:
			_flash(_disc(0.8, BLINK_COLOR), at)
		elif event.target == SimEvent.Spell.IMPACT:
			_flash(_disc(event.radius, IMPACT_COLOR), at)


func refresh() -> void:
	_show_zones()
	for each: Dictionary in _flashes.duplicate():
		if world.clock() - each["tick"] >= SHOWN_TICKS:
			each["node"].queue_free()
			_flashes.erase(each)


## How many zones and flashes are in view.
func shown() -> Vector2i:
	var zones := _zones.filter(func(node: MeshInstance3D) -> bool: return node.visible)
	return Vector2i(zones.size(), _flashes.size())


func clear() -> void:
	NodePool.free_all(_zones)
	NodePool.free_all(_rocks)
	_zones.clear()
	_rocks.clear()
	for each: Dictionary in _flashes:
		each["node"].queue_free()
	_flashes.clear()


## A disc for each zone, which turns and pulses, and a falling rock for a meteor.
func _show_zones() -> void:
	var zones := world.simulation.zones
	while _zones.size() < zones.size():
		_zones.append(_add(_disc(1.0, ZONE_COLORS[0])))
		_rocks.append(_add(_rock()))
	for index in _zones.size():
		_zones[index].visible = index < zones.size()
		_rocks[index].visible = index < zones.size() and zones[index].kind == Zone.Kind.METEOR
		if index < zones.size():
			_show_zone(_zones[index], _rocks[index], zones[index])


func _show_zone(node: MeshInstance3D, rock: MeshInstance3D, zone: Zone) -> void:
	var tick := world.simulation.tick_count
	var pulse := 1.0 + 0.05 * sin(tick * 0.4)
	var size := zone.radius * pulse
	node.position = Vector3(zone.at.x, HEIGHT, zone.at.y)
	node.scale = Vector3(size, 1, size)
	node.rotation.y = tick * (0.15 if zone.kind == Zone.Kind.VORTEX else 0.02)
	(node.material_override as StandardMaterial3D).albedo_color = ZONE_COLORS[zone.kind]
	var left := float(zone.until - tick) / maxi(zone.until - zone.from, 1)
	rock.position = Vector3(zone.at.x, METEOR_HEIGHT * left + 0.5, zone.at.y)


## A fan of shards as far and as wide as the wave reaches.
func _wave(caster: SimActor, way: Vector2) -> void:
	var skill := caster.stats.command("ice_wave") as AreaSkill
	if skill == null:
		return
	var fan := Node3D.new()
	var half := deg_to_rad(skill.attack.arc_degrees) / 2.0
	var reach := caster.reach(skill.attack)
	for index in 7:
		var turned := way.rotated(lerpf(-half, half, index / 6.0))
		var shard := _part(_box(Vector3(0.25, 0.15, reach)), WAVE_COLOR)
		shard.basis = Basis(Vector3.UP, atan2(turned.x, turned.y))
		shard.position = Vector3(turned.x, 0, turned.y) * reach / 2.0
		fan.add_child(shard)
	_flash(fan, Vector3(caster.position.x, HEIGHT, caster.position.y))


func _flash(node: Node3D, at: Vector3) -> void:
	node.position = at
	add_child(node)
	_flashes.append({"node": node, "tick": world.clock()})


func _add(node: MeshInstance3D) -> MeshInstance3D:
	add_child(node)
	return node


## A zone is drawn with radius 1 and scaled to its own.
static func _disc(radius: float, color: Color) -> MeshInstance3D:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	disc.radial_segments = 24
	disc.rings = 1
	return _part(disc, color)


static func _rock() -> MeshInstance3D:
	var rock := SphereMesh.new()
	rock.radius = 0.7
	rock.height = 1.4
	rock.radial_segments = 6
	rock.rings = 3
	return _part(rock, IMPACT_COLOR)


static func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


static func _part(mesh: Mesh, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	return node
