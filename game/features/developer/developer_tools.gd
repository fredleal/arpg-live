extends Node
## Autoload `DeveloperTools`: gives every `World` a developer panel, in the builds that have one and
## when the address asks for it, and lets it obey developer commands there.

const PANEL: PackedScene = preload("res://features/developer/developer_panel.tscn")
## `task export` writes this file into the builds that get the panel (ADR 0018).
const FLAG := "res://developer_panel.flag"

## Tests turn it off to act as a build without the panel.
var enabled := OS.has_feature("editor") or FileAccess.file_exists(FLAG) and _is_wanted()


# Not `_ready`: by then the nodes of the first scene are already in the tree.
func _enter_tree() -> void:
	get_tree().node_added.connect(_on_node_added)


## Whether an address query asks for the panel: a test scene and `?dev=1` do. Who opens the plain
## address of a test build is there to play, and sees the game as it is published.
func is_asked_for(query: String) -> bool:
	var is_test_scene := not SceneCatalog.requested_name(query).is_empty()
	return is_test_scene or BrowserAddress.parameter(query, "dev") == "1"


func _is_wanted() -> bool:
	return not OS.has_feature("web") or is_asked_for(BrowserAddress.new().query())


func _on_node_added(node: Node) -> void:
	if node is World and enabled:
		node.allows_developer = true
		_capture_errors(node)
		var panel: DeveloperPanel = PANEL.instantiate()
		panel.world = node
		# The world is still being set up: it cannot take a child yet.
		node.add_child.call_deferred(panel)


## Collects the errors for as long as the world is in the tree, also the ones of its setup.
func _capture_errors(world: World) -> void:
	var capture := ErrorCapture.new(world.history)
	OS.add_logger(capture)
	world.tree_exited.connect(OS.remove_logger.bind(capture), CONNECT_ONE_SHOT)
