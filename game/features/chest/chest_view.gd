class_name ChestView
extends Node3D
## Shows the chests of one world, and says over a shut chest near the hero why it is shut or how to
## open it. It only draws.

const MARKER: PackedScene = preload("res://features/chest/chest_marker.tscn")
## Meters from the hero within which a chest has a text.
const TEXT_REACH := 4.0

var _world: World
var _hero_id := 0


## Call it again when the world has a new run.
func follow(world: World, hero_id: int) -> void:
	_world = world
	_hero_id = hero_id
	NodePool.free_all(get_children())
	refresh()


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	if _world == null:
		return
	var chests := _world.simulation.chests
	while get_child_count() < chests.size():
		add_child(MARKER.instantiate())
	for index in get_child_count():
		var marker: ChestMarker = get_child(index)
		marker.visible = index < chests.size()
		if marker.visible:
			marker.show_chest(chests[index], _words(chests[index]))
		else:
			marker.show_text("")


## "" for no text: the chest is open or far from the hero.
func _words(chest: Chest) -> String:
	var hero := _world.simulation.actor(_hero_id)
	if chest.opened or hero == null or hero.position.distance_to(chest.position) > TEXT_REACH:
		return ""
	var left := ChestRules.guards_left(_world.simulation, chest)
	return tr("CHEST_GUARDED") % left if left > 0 else tr("CHEST_READY")
