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
## Everything after the path, such as `?scene=example&seed=3`.
func query() -> String:
	return str(_window().location.search)


## The value of `key` in an address query, or "" if there is none.
static func parameter(address_query: String, key: String) -> String:
	for pair in address_query.trim_prefix("?").split("&", false):
		if pair.begins_with(key + "="):
			return pair.trim_prefix(key + "=").uri_decode()
	return ""


## The address of the page without its query. Only for the web build.
func page() -> String:
	return str(_window().location.origin) + str(_window().location.pathname)


## The address that opens the dungeon of `seed_value` at `page_address`.
static func link(page_address: String, seed_value: int) -> String:
	return "%s?seed=%d" % [page_address, seed_value]


## The parameters of an address query without `scene`, each with a leading `&`.
static func other_parameters(address_query: String) -> String:
	var others := ""
	for pair in address_query.trim_prefix("?").split("&", false):
		if not pair.begins_with("scene="):
			others += "&" + pair
	return others


func scene_name() -> String:
	return SceneCatalog.requested_name(query())


func is_scene_entry() -> bool:
	return str(_window().history.state) == SCENE_ENTRY


## Turns the current entry into the menu.
func show_menu() -> void:
	var menu := SceneCatalog.START_SCENE.get_file().get_basename()
	_window().history.replaceState("", "", "%s?scene=%s" % [_window().location.pathname, menu])


## `others` are more parameters, as `other_parameters` gives them.
func push_scene(scene: String, others: String = "") -> void:
	var values := [_window().location.pathname, scene.uri_encode(), others]
	var url := "%s?scene=%s%s" % values
	_window().history.pushState(SCENE_ENTRY, "", url)


func go_back() -> void:
	_window().history.back()


func _window() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("window")
