extends Control
## The pieces of the church, one button each, to hear them one by one.

const NAMES: Array[String] = [
	"Floor 1", "Floor 2", "Floor 3", "Drums of a crowd", "Boss", "Win", "Death"
]

var player := AudioStreamPlayer.new()

@onready var _list: VBoxContainer = $List


func _ready() -> void:
	add_child(player)
	player.volume_linear = ChurchMusic.VOLUME
	var pieces := ChurchMusic.PIECES + ChurchMusic.ENDS.values()
	for at in NAMES.size():
		_add_button(NAMES[at], _play.bind(pieces[at]))
	_add_button("Stop", player.stop)


func _play(piece: AudioStream) -> void:
	player.stream = piece
	player.play()


func _add_button(text: String, pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(400, 80)
	button.add_theme_font_size_override("font_size", 36)
	button.pressed.connect(pressed)
	_list.add_child(button)
