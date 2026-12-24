class_name HealthLabel
extends Label3D
## Shows the health of one actor as "current / maximum".

var _world: World
var _actor_id: int


func _process(_delta: float) -> void:
	refresh()


func follow(world: World, actor_id: int) -> void:
	_world = world
	_actor_id = actor_id
	refresh()


func refresh() -> void:
	if _world == null:
		return
	var health := _world.simulation.actor(_actor_id).health
	text = "%d / %d" % [health.current, health.maximum]
