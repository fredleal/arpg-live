class_name TabWatch
extends RefCounted
## Tells when a browser hides the tab or shows it again. Does nothing outside the web.

var _listener: JavaScriptObject


## Call `stop` before what `callback` uses is freed.
func start(callback: Callable) -> void:
	if not OS.has_feature("web"):
		return
	_listener = JavaScriptBridge.create_callback(func(_a: Array) -> void: callback.call())
	_document().addEventListener("visibilitychange", _listener)


func stop() -> void:
	if _listener:
		_document().removeEventListener("visibilitychange", _listener)


func _document() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("document")
