class_name PageCalls
extends RefCounted
## Lets the page of the web build drive a scene, such as `replayOpen(text)` and `replayStep(ticks)`.


## `calls` maps the name the page uses to what it does with the arguments. Keep what it returns,
## because the browser drops a callback that nothing references.
static func listen(calls: Dictionary[String, Callable]) -> Array[JavaScriptObject]:
	var window := JavaScriptBridge.get_interface("window")
	var kept: Array[JavaScriptObject] = []
	for name: String in calls:
		kept.append(JavaScriptBridge.create_callback(calls[name]))
		window[name] = kept[-1]
	return kept


## Puts `state` in `window[name]`, once the new state is on the screen.
static func answer(tree: SceneTree, name: String, state: Dictionary) -> void:
	await tree.process_frame
	await tree.process_frame
	var window := JavaScriptBridge.get_interface("window")
	window[name] = JSON.stringify(state)
