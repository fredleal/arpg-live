class_name GameOptions
extends RefCounted
## The options of the player, kept in `PlayerSave`: sound volume, language and full screen.

## In percent.
var volume := 100
## One of `Language.CHOICES`, or "" for the one of the browser or the system.
var language := ""
var full_screen := false


static func load_from(path: String) -> GameOptions:
	var kept := PlayerSave.load_file(path).options
	var options := GameOptions.new()
	# The file can hold any value of these kinds.
	if kept.get("volume") is float:
		options.volume = clampi(int(kept["volume"]), 0, 100)
	if str(kept.get("language")) in Language.CHOICES:
		options.language = str(kept["language"])
	options.full_screen = kept.get("full_screen") is bool and kept["full_screen"]
	return options


func keep(path: String) -> void:
	var save := PlayerSave.load_file(path)
	save.options.merge({"volume": volume, "language": language, "full_screen": full_screen}, true)
	var error := save.save_file(path)
	if error != OK:
		push_warning("The options were not saved: %s" % error_string(error))


## Sets the volume and the language. `?lang=` in the address wins over the kept language.
func apply(address_query: String) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(volume / 100.0))
	if not language.is_empty() and BrowserAddress.parameter(address_query, "lang").is_empty():
		TranslationServer.set_locale(language)


## Some browsers, such as Safari on an iPhone, do not allow it.
static func full_screen_allowed() -> bool:
	if not OS.has_feature("web"):
		return true
	return bool(JavaScriptBridge.eval("!!document.fullscreenEnabled", true))


## A browser does it only while it handles a press.
static func show_full_screen(on: bool) -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)
