class_name ShakeChoice
## Whether strong hits may shake the camera: the option `camera_shake` of `PlayerSave`. Until the
## player chooses, the reduced motion setting of the browser or the system decides.

const OPTION := "camera_shake"


static func is_on(path: String = PlayerSave.PATH) -> bool:
	return decide(PlayerSave.load_file(path).options, _less_motion())


static func decide(options: Dictionary, less_motion: bool) -> bool:
	var chosen: Variant = options.get(OPTION)
	return chosen if chosen is bool else not less_motion


static func keep(on: bool, path: String = PlayerSave.PATH) -> void:
	# Loaded again, so that the other options stay as they are now.
	var save := PlayerSave.load_file(path)
	save.options[OPTION] = on
	var error := save.save_file(path)
	if error != OK:
		push_warning("The shake choice was not saved: %s" % error_string(error))


static func _less_motion() -> bool:
	if OS.has_feature("web"):
		var script := "matchMedia('(prefers-reduced-motion: reduce)').matches"
		return bool(JavaScriptBridge.eval(script, true))
	# 1 is yes, 0 is no and -1 is unknown.
	return DisplayServer.accessibility_should_reduce_animation() == 1
