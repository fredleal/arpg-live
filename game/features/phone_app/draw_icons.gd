## The `task icons` command: saves every size of `AppIcon`.
extends SceneTree


func _init() -> void:
	for size: int in AppIcon.SIZES:
		var error := AppIcon.draw(size).save_png(AppIcon.path(size))
		if error != OK:
			printerr("Could not save %s: %s" % [AppIcon.path(size), error_string(error)])
			quit(1)
			return
	quit()
