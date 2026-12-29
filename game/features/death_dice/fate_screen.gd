class_name FateScreen
extends CanvasLayer
## The one screen that says what the dice of death did, with a line of the demon and one button to
## the square. The result is already saved: this only shows it, until the button is pressed.

## Set by the game.
var world: World

## The save whose fate is shown.
var _path := ""

@onready var _title: Label = $Shade/Center/Rows/Line
@onready var _what: Label = $Shade/Center/Rows/What
@onready var _free: Label = $Shade/Center/Rows/Free
@onready var _button: Button = $Shade/Center/Rows/GoOn


func _ready() -> void:
	hide()
	_button.pressed.connect(go_on)


## Shows the unseen result of the save at `path`, if it has one. The world waits meanwhile.
func show_fate(path: String) -> void:
	var fate: Dictionary = {} if path.is_empty() else PlayerSave.load_file(path).death.fate
	if fate.is_empty():
		hide()
		return
	_path = path
	var key := "FATE_%s" % str(fate.result).to_upper()
	_title.text = key
	_what.text = _words(fate, tr(key + "_WHAT"))
	_free.visible = fate.free
	show()
	world.paused = true
	_button.grab_focus()


func go_on() -> void:
	var save := PlayerSave.load_file(_path)
	save.death.fate = {}
	save.save_file(_path)
	hide()
	world.paused = false


func _words(fate: Dictionary, text: String) -> String:
	if not str(fate.item).is_empty():
		return text % tr(fate.item)
	return text % fate.amount if fate.amount > 0 else text
