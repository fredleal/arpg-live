class_name SaveNotice
extends CanvasLayer
## Tells the player the news of `SaveNews`, one after another. It goes away by itself, takes no
## input and never pauses the game.

## How long each news is shown, in seconds.
const SHOWN_FOR := 8.0
const BETWEEN_LOOKS := 1.0

var _left := 0.0
var _until_look := 0.0
## Whether a news of the save is on the screen, and the line that waits for it to end.
var _tells_news := false
var _after := ""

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
	var said := _after
	_after = ""
	var news := said if not said.is_empty() else SaveNews.take()
	_tells_news = said.is_empty() and not news.is_empty()
	_box.visible = not news.is_empty()
	if _box.visible:
		_show(news)


## Shows the line of `key` of `texts.csv` at once, or after a news of the save that is on the
## screen: that one is told only once, so it is not cut short.
func say(key: String) -> void:
	if _tells_news:
		_after = key
	else:
		_show(key)


## The label follows the language.
func _show(key: String) -> void:
	_box.visible = true
	_text.text = key
	_left = SHOWN_FOR
