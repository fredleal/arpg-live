class_name TownScenery
extends Node3D
## What stands in the square and only draws: the church with its door and name, the fire and the two
## villagers.

const STONE := Color(0.22, 0.22, 0.27)
const ROOF := Color(0.13, 0.11, 0.13)
const DARK := Color(0.02, 0.015, 0.02)
const WOOD := Color(0.2, 0.12, 0.08)
const HERO: PackedScene = preload("res://features/hero/hero.tscn")
const CLOTHES: Array[Color] = [Color(0.32, 0.24, 0.18), Color(0.19, 0.23, 0.33)]
## Each block of a part: its middle and its size. The door is between x 5 and 7, behind the walls.
const CHURCH: Array[Array] = [
	[Vector3(3.5, 1.6, -0.4), Vector3(3, 3.2, 0.8)],
	[Vector3(8.5, 1.6, -0.4), Vector3(3, 3.2, 0.8)],
	[Vector3(6, 2.9, -0.4), Vector3(2, 0.8, 0.8)],
]
const ROOFS: Array[Array] = [
	[Vector3(6, 3.45, -0.4), Vector3(4, 0.3, 1)],
	[Vector3(6, 3.75, -0.4), Vector3(2.4, 0.3, 1)],
	[Vector3(6, 4.3, -0.4), Vector3(0.14, 0.8, 0.14)],
	[Vector3(6, 4.45, -0.4), Vector3(0.5, 0.14, 0.14)],
]
const DOORWAY: Array[Array] = [[Vector3(6, 1.25, -0.6), Vector3(2, 2.5, 0.1)]]
const LOGS: Array[Array] = [
	[Vector3(8.5, 0.08, 4.0), Vector3(0.9, 0.16, 0.18)],
	[Vector3(8.5, 0.18, 4.0), Vector3(0.18, 0.16, 0.9)],
]
## The flames of the torches by the door and of the fire, which `TorchView` draws and lights.
const FLAMES: Array[Vector3] = [
	Vector3(4.6, 2.0, 0.15), Vector3(7.4, 2.0, 0.15), Vector3(8.5, 0.5, 4.0)
]


func _init() -> void:
	name = "Scenery"
	for part: Array in [[CHURCH, STONE], [ROOFS, ROOF], [DOORWAY, DARK], [LOGS, WOOD]]:
		add_child(_joined(part[0], part[1]))
	add_child(_church_name())
	for index in TownSquare.VILLAGERS.size():
		add_child(_villager(TownSquare.VILLAGERS[index], CLOTHES[index]))


func _ready() -> void:
	Glow.on(self)


static func _church_name() -> Label3D:
	var said := Label3D.new()
	said.name = "ChurchName"
	said.add_to_group(HintTaken.GROUP)
	said.text = "CHURCH"
	said.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	said.no_depth_test = true
	said.fixed_size = false
	# 14 points of a phone, upright.
	said.pixel_size = 0.021
	said.outline_size = 12
	said.position = Vector3(6, 2.6, 0.6)
	return said


## The body of the hero all in one dull colour. It follows no actor, so it stands still.
static func _villager(at: Vector2, clothes: Color) -> Node3D:
	var body: Node3D = HERO.instantiate()
	body.position = Vector3(at.x, 0, at.y)
	# It faces the camera.
	body.rotation.y = PI * 1.25
	var material := StandardMaterial3D.new()
	material.albedo_color = clothes
	for part: Node in body.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).material_override = material
	return body


## The blocks of one colour as one mesh, which is drawn at once.
static func _joined(blocks: Array, color: Color) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	var box := BoxMesh.new()
	for block: Array in blocks:
		box.size = block[1]
		tool.append_from(box, 0, Transform3D(Basis.IDENTITY, block[0]))
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	tool.set_material(material)
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	return mesh
