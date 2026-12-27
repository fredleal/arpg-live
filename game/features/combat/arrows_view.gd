class_name ArrowsView
extends Node3D
## Draws every arrow in the air of one world. The front of an arrow is -Z. It only draws.

const ARROW: PackedScene = preload("res://features/combat/arrow.tscn")
## Meters above the floor.
const HEIGHT := 0.9

var world: World

var _drawn: Array[Node3D] = []
## The run whose arrows the nodes were made for.
var _run: Simulation


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	if _run != world.simulation:
		_run = world.simulation
		NodePool.free_all(_drawn)
		_drawn.clear()
	# A bolt that bursts is drawn by `MagicView`.
	var arrows := world.simulation.arrows.filter(
		func(each: Arrow) -> bool: return each.attack.burst_radius <= 0.0
	)
	while _drawn.size() < arrows.size():
		var node: Node3D = ARROW.instantiate()
		_drawn.append(node)
		add_child(node)
	for index in _drawn.size():
		_drawn[index].visible = index < arrows.size()
		if index < arrows.size():
			_place(_drawn[index], arrows[index])


## How many arrows are drawn now.
func shown() -> int:
	return _drawn.filter(func(node: Node3D) -> bool: return node.visible).size()


func _place(node: Node3D, arrow: Arrow) -> void:
	node.position = Vector3(arrow.position.x, HEIGHT, arrow.position.y)
	var way := arrow.position.direction_to(arrow.end)
	node.basis = Basis.looking_at(Vector3(way.x, 0, way.y))
