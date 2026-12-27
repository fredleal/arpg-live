class_name RangeRings
extends Node3D
## Draws on the floor how far each living actor hits and how far it notices its prey.

const REACH_COLOR := Color(1, 0.3, 0.2)
const DETECTION_COLOR := Color(1, 0.85, 0.1)
## Meters.
const WIDTH := 0.08
## Above the floor, so that they do not flicker into each other.
const LIFT := 0.06

var world: World


func _process(_delta: float) -> void:
	if visible:
		refresh()


## One child per ring, reused from frame to frame.
func refresh() -> void:
	var used := 0
	for each: SimActor in world.simulation.actors():
		if each.health.is_dead():
			continue
		for attack: AttackStats in [Item.basic_attack(each), each.stats.volley]:
			if attack and attack.reach > 0:
				_show_ring(used, each.position, each.reach(attack), REACH_COLOR)
				used += 1
		if each.stats.detection > 0:
			_show_ring(used, each.position, each.stats.detection, DETECTION_COLOR)
			used += 1
	for index in range(used, get_child_count()):
		get_child(index).hide()


func _show_ring(index: int, center: Vector2, radius: float, color: Color) -> void:
	if index == get_child_count():
		add_child(_new_ring())
	var ring: MeshInstance3D = get_child(index)
	var torus: TorusMesh = ring.mesh
	torus.inner_radius = radius - WIDTH / 2
	torus.outer_radius = radius + WIDTH / 2
	var material: StandardMaterial3D = torus.material
	material.albedo_color = color
	ring.position = Vector3(center.x, LIFT, center.y)
	ring.show()


func _new_ring() -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.rings = 96
	torus.ring_segments = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = material
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	return ring
