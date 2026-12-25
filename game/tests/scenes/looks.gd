extends GridContainer
## A contact sheet of the looks: the same dungeon fight in each, side by side. Each pauses soon
## after the first hit on the hero.

const FIGHT: PackedScene = preload("res://tests/scenes/dungeon_fight.tscn")


func _ready() -> void:
	columns = 2
	add_theme_constant_override("h_separation", 2)
	add_theme_constant_override("v_separation", 2)
	for look: DungeonLook in DungeonLooks.ALL:
		add_child(_picture(look))
	resized.connect(_fit)
	_fit()


func _picture(look: DungeonLook) -> SubViewportContainer:
	var container := SubViewportContainer.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.stretch = true
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size_2d_override_stretch = true
	var fight := FIGHT.instantiate()
	(fight.get_node("Looks") as DungeonLookView).fixed = look
	viewport.add_child(fight)
	container.add_child(viewport)
	return container


## Each picture is laid out as a whole screen and shown at half its size, so that texts fit.
func _fit() -> void:
	for container: SubViewportContainer in get_children():
		(container.get_child(0) as SubViewport).size_2d_override = Vector2i(size)
