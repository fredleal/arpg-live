class_name SaveNotice
extends CanvasLayer
## Tells the player the news of `SaveNews`, one after another. It goes away by itself, takes no
## input and never pauses the game.

## How long each news is shown, in seconds.
const SHOWN_FOR := 8.0
const BETWEEN_LOOKS := 1.0

var _left := 0.0
var _until_look := 0.0

@onready var _box: Control = $Box
@onready var _text: Label = $Box/Panel/Text


func _ready() -> void:
	BrowserStorage.watch()


func _process(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = BETWEEN_LOOKS
		if BrowserStorage.has_failed():
			SaveNews.add(SaveNews.NOT_KEPT)
	advance(delta)


## Also for tests, which do not wait.
func advance(seconds: float) -> void:
	_left -= seconds
	if _left > 0.0:
		return
	var news := SaveNews.take()
	_box.visible = not news.is_empty()
	if _box.visible:
		say(news)


## Shows the line of `key` of `texts.csv` at once. The label follows the language.
func say(key: String) -> void:
	_box.visible = true
	_text.text = key
	_left = SHOWN_FOR
