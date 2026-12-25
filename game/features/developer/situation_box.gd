class_name SituationBox
extends ColorRect
## Copies the moment of one world as a text, and opens such a text again (`Situation`).

## `task export` writes the commit here.
const VERSION_FILE := "res://version.txt"
const COPIED := "Copied. If pasting gives nothing, copy the selected text by hand."
const TOO_LONG := "Too long for a GitHub issue: saved as the file %s."
const NOT_RECORDED := "This run is not recorded, so there is nothing to copy."
const RUN_TOO_LONG := "Nothing copied: after %d ticks the run is too long to open again."
const TOO_MANY := "Nothing copied: with over %d actors there are too many actors to open again."
const PASTE := "Paste a copied situation above, then press Load."
const CHANGED := (
	"Careful: the rules changed since version %s. "
	+ "This is NOT the moment that was copied, the hash differs."
)

var world: World

@onready var field: SituationField = $Field
@onready var message: Label = $Bottom/Message


func _ready() -> void:
	$Bottom/Buttons/Load.pressed.connect(_load)
	$Bottom/Buttons/Close.pressed.connect(hide)


func copy() -> void:
	show()
	# Still possible before the first tick, when nothing has recorded the run yet.
	world.record()
	var recording := world.recording()
	var problem := _why_not(recording, world.simulation.actors().size())
	if problem:
		field.present("")
		message.text = problem
		return
	var scene := world.owner.scene_file_path.get_file().get_basename() if world.owner else ""
	var about := {"version": _version(), "scene": scene}
	about["events"] = world.history.events()
	about["errors"] = world.history.errors()
	_hand_over(Situation.write(recording, world.simulation, about))


## Empty when `recording` can be copied.
static func _why_not(recording: Dictionary, actors: int) -> String:
	if recording.is_empty():
		return NOT_RECORDED
	if recording["ticks"] > RunData.MAX_TICKS:
		return RUN_TOO_LONG % RunData.MAX_TICKS
	if actors > RunData.MAX_ACTORS:
		return TOO_MANY % RunData.MAX_ACTORS
	return ""


func ask() -> void:
	show()
	field.present("")
	message.text = PASTE


func _hand_over(text: String) -> void:
	field.present(text)
	if text.length() <= Situation.ISSUE_LIMIT:
		DisplayServer.clipboard_set(text)
		message.text = COPIED
		return
	var file_name := "situation-tick-%d.json" % world.simulation.tick_count
	message.text = TOO_LONG % _save(file_name, text)


## Returns where the file went.
func _save(file_name: String, text: String) -> String:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), file_name, "application/json")
		return file_name
	var path := "user://" + file_name
	FileAccess.open(path, FileAccess.WRITE).store_string(text)
	return ProjectSettings.globalize_path(path)


func _load() -> void:
	var check := DataCheck.new()
	var situation := Situation.read(field.content(), check)
	var errors := check.errors
	if errors.is_empty():
		errors = world.open(situation["recording"])
	if not errors.is_empty():
		message.text = "Nothing changed. " + "; ".join(errors.slice(0, 3))
	elif StateHash.of(world.simulation) != situation["hash"]:
		message.text = CHANGED % situation["version"]
	else:
		hide()


static func _version() -> String:
	var commit := FileAccess.get_file_as_string(VERSION_FILE).strip_edges()
	return commit if commit else "editor"
