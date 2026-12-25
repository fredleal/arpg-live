class_name SoundChoice
## Whether the player wants sound, kept in a file for the next visit. In a browser, `user://` is
## kept by the page.

const PATH := "user://sound.cfg"
const SECTION := "sound"
const KEY := "on"


## On until the player says otherwise.
static func is_on(path: String) -> bool:
	var file := ConfigFile.new()
	# A missing file leaves it empty, so the default is used.
	file.load(path)
	return file.get_value(SECTION, KEY, true)


static func keep(path: String, on: bool) -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, KEY, on)
	var error := file.save(path)
	if error != OK:
		push_warning("The sound choice was not saved: %s" % error_string(error))
