class_name KeptStore
extends RefCounted
## One text kept between visits, under a path. A browser keeps it in `localStorage`: that write is
## done at once, while one to `user://` may never reach the disk of a tab that is being closed.


static func write(path: String, text: String) -> void:
	if OS.has_feature("web"):
		var code := "localStorage.setItem(%s, %s)"
		_in_browser(code % [JSON.stringify(path), JSON.stringify(text)])
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("The run was not kept: %s" % error_string(FileAccess.get_open_error()))
	else:
		file.store_string(text)


## "" when nothing is kept.
static func read(path: String) -> String:
	if OS.has_feature("web"):
		var found: Variant = _in_browser("localStorage.getItem(%s)" % JSON.stringify(path))
		return found if found is String else ""
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


static func remove(path: String) -> void:
	if OS.has_feature("web"):
		_in_browser("localStorage.removeItem(%s)" % JSON.stringify(path))
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## A browser that keeps nothing, or is full, must not stop the game.
static func _in_browser(code: String) -> Variant:
	var guarded := "(()=>{try{return %s}catch(e){console.warn(e);return null}})()"
	return JavaScriptBridge.eval(guarded % code, true)
