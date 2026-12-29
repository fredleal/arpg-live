class_name GameOptions
extends RefCounted
## The options of the player, kept in `PlayerSave`: sound volume, language, text size,
## brightness and full screen.

const SCREENS: Array[String] = ["", "computer", "touch"]

## In percent.
var volume := 100
## One of `Language.CHOICES`, or "" for the one of the browser or the system.
var language := ""
var full_screen := false
var large_text := false
## One of `SCREENS`: "" lets the last input choose the layout.
var screen := ""
var bright := false
## The address that `apply` last got.
var address_query := ""


static func load_from(path: String) -> GameOptions:
	var kept := PlayerSave.load_file(path).options
	var options := GameOptions.new()
	# The file can hold any value of these kinds.
	if kept.get("volume") is float:
		options.volume = clampi(int(kept["volume"]), 0, 100)
	if str(kept.get("language")) in Language.CHOICES:
		options.language = str(kept["language"])
	options.full_screen = kept.get("full_screen") is bool and kept["full_screen"]
	options.large_text = kept.get("large_text") is bool and kept["large_text"]
	if str(kept.get("screen")) in SCREENS:
		options.screen = str(kept["screen"])
	options.bright = kept.get("bright") is bool and kept["bright"]
	return options


func keep(path: String) -> void:
	var save := PlayerSave.load_file(path)
	var chosen := {"volume": volume, "language": language, "full_screen": full_screen}
	chosen["large_text"] = large_text
	chosen["screen"] = screen
	chosen["bright"] = bright
	save.options.merge(chosen, true)
	var error := save.save_file(path)
	if error != OK:
		push_warning("The options were not saved: %s" % error_string(error))


## Sets volume, text size, brightness and language. `?lang=` wins over the kept language.
func apply(query: String) -> void:
	address_query = query
	AudioServer.set_bus_volume_db(0, linear_to_db(volume / 100.0))
	TextSize.apply(Engine.get_main_loop() as SceneTree, large_text)
	ScreenLayout.choice = screen
	Brightness.high = bright
	if not language.is_empty() and BrowserAddress.parameter(query, "lang").is_empty():
		TranslationServer.set_locale(language)


## Takes the language after the shown one. The player asks now, so `?lang=` has no say anymore.
func change_language() -> void:
	var choices := Language.CHOICES
	language = choices[(choices.find(Language.shown()) + 1) % choices.size()]
	address_query = ""


## Some browsers, such as Safari on an iPhone, do not allow it.
static func full_screen_allowed() -> bool:
	if not OS.has_feature("web"):
		return true
	return bool(JavaScriptBridge.eval("!!document.fullscreenEnabled", true))


## A browser does it only while it handles a press.
static func show_full_screen(on: bool) -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)
