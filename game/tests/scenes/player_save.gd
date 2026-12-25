extends Control
## Shows the saved data and changes it, so that a reload can prove that it stays. It has a file
## of its own: it never touches the data of the game.

const PATH := "user://player_save_scene.json"

var _save: PlayerSave

@onready var _values: Label = $Lines/Values
@onready var _win: Button = $Lines/Win


func _ready() -> void:
	_save = PlayerSave.load_file(PATH)
	_win.pressed.connect(_on_win_pressed)
	_show()


## Stands for a won dungeon: the next seed, and the sound turned on or off.
func _on_win_pressed() -> void:
	_save.dungeons_won += 1
	_save.last_seed += 1
	_save.options["sound"] = not _save.options.get("sound", false)
	_save.save_file(PATH)
	_show()


func _show() -> void:
	var sound := "on" if _save.options.get("sound", false) else "off"
	var values := [_save.dungeons_won, _save.last_seed, sound]
	_values.text = "Dungeons won: %d\nLast seed: %d\nSound: %s" % values
