class_name BrowserAddress
extends RefCounted
## The address bar and the history of the browser. Only for the web build.

## Marks a history entry that has the menu right behind it.
const SCENE_ENTRY := "scene"

var _listener: JavaScriptObject


## Calls `callback` after the browser goes back or forward.
func on_moved(callback: Callable) -> void:
	# The browser drops the listener if nothing keeps a reference to it.
	_listener = JavaScriptBridge.create_callback(func(_arguments: Array) -> void: callback.call())
	_window().addEventListener("popstate", _listener)


## The value of `scene` in the address, or "" on the game.
func scene_name() -> String:
	return SceneCatalog.requested_name(str(_window().location.search))


func is_scene_entry() -> bool:
	return str(_window().history.state) == SCENE_ENTRY


## Turns the current entry into the menu.
func show_menu() -> void:
	var menu := SceneCatalog.START_SCENE.get_file().get_basename()
	_window().history.replaceState("", "", "%s?scene=%s" % [_window().location.pathname, menu])


func push_scene(scene: String) -> void:
	var url := "%s?scene=%s" % [_window().location.pathname, scene.uri_encode()]
	_window().history.pushState(SCENE_ENTRY, "", url)


func go_back() -> void:
	_window().history.back()


func _window() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("window")
