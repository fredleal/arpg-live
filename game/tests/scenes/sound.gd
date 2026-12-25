extends Control
## One button per sound of a fight, and the button that turns the sound off.

@onready var _sounds: FightSounds = $FightSounds
@onready var _list: VBoxContainer = $Kinds


func _ready() -> void:
	for kind_name: String in SoundMaker.Kind:
		var button := Button.new()
		button.name = kind_name
		button.text = kind_name.capitalize()
		button.custom_minimum_size = Vector2(360, 88)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 40)
		button.pressed.connect(_sounds.play.bind(SoundMaker.Kind[kind_name]))
		_list.add_child(button)
