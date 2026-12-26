class_name WaveView
extends Node3D
## Shows on the floor where the enemies of the waves will arrive. A shut door needs no drawing of
## its own: it is wall, which the view of the floor draws. It only draws.

const WARNING: PackedScene = preload("res://features/waves/spawn_warning.tscn")
## Meters.
const RADIUS := 0.7

var _world: World


func follow(world: World) -> void:
	_world = world


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	if _world == null:
		return
	var shown := 0
	for arena: Arena in _world.simulation.waves.arenas:
		for warning: Dictionary in arena.warnings:
			var left := float(warning["due"] - _world.simulation.tick_count)
			_show(shown, warning["at"], left / arena.plan.warning_ticks)
			shown += 1
	for index in range(shown, get_child_count()):
		(get_child(index) as Node3D).hide()


## How many warnings are on the floor.
func shown() -> int:
	return get_children().filter(func(each: Node3D) -> bool: return each.visible).size()


func _show(index: int, at: Vector2, left: float) -> void:
	if index == get_child_count():
		add_child(WARNING.instantiate())
	var warning: PrepareWarning = get_child(index)
	warning.position = Vector3(at.x, 0, at.y)
	warning.show()
	warning.show_fill(RADIUS, left)
