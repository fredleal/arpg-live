class_name GoldView
extends Node3D
## Shows the gold of one world: the piles on the floor, and how much the hero has taken in the run.
## It only draws.

const COLOR := Color(1.0, 0.76, 0.2)

var _world: World
var _coin := CylinderMesh.new()

@onready var _piles: Node3D = $Piles
@onready var _held: Label = $Hud/Held


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR
	material.emission_enabled = true
	material.emission = COLOR * 0.5
	_coin.top_radius = 0.16
	_coin.bottom_radius = 0.22
	_coin.height = 0.14
	# A coin is small on the screen: few sides, so that many piles cost little to draw.
	_coin.radial_segments = 8
	_coin.rings = 0
	_coin.material = material


## Call it again when the world has a new run.
func follow(world: World) -> void:
	_world = world
	NodePool.free_all(_piles.get_children())
	refresh()


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	if _world == null:
		return
	var gold := _world.simulation.gold
	while _piles.get_child_count() < gold.piles.size():
		var coin := MeshInstance3D.new()
		coin.mesh = _coin
		_piles.add_child(coin)
	for index in _piles.get_child_count():
		var coin: MeshInstance3D = _piles.get_child(index)
		coin.visible = index < gold.piles.size()
		if coin.visible:
			var at := gold.piles[index].position
			coin.position = Vector3(at.x, _coin.height / 2.0, at.y)
	# Nothing to tell before the first pile.
	_held.visible = gold.held > 0
	_held.text = tr("GOLD") % gold.held
