class_name FightHud
extends CanvasLayer
## Draws the health of both sides and, at the end, who won. One tap, or the accept key or button,
## asks to restart, but not right after the message appears: a player still attacking would not
## read it.

signal restart_requested

## How long the message takes no press after it appears.
const DEAF_SECONDS := 0.5

## Off when something else, over the button, says who won.
var shows_message := true

var _deaf_left := 0.0
## True while the press on the message is one that started after the deaf time.
var _press_counts := false

@onready var _hero: Label = $HeroHealth
@onready var _enemy: Label = $EnemyHealth
@onready var _end: Button = $End
@onready var _shade: ColorRect = $Shade


func _ready() -> void:
	# Not `disabled`: a disabled button still remembers a press, and takes its release later.
	_end.button_down.connect(_on_end_down)
	_end.pressed.connect(_on_end_pressed)


func _process(delta: float) -> void:
	advance(delta)


## Without `enemy`, only the health of the hero is shown. `enemy_text` says who the other is.
func show_health(hero: Health, enemy: Health = null, enemy_text: String = "ENEMY_HEALTH") -> void:
	_hero.text = tr("HERO_HEALTH") % [hero.current, hero.maximum]
	_enemy.visible = enemy != null
	if enemy:
		_enemy.text = tr(enemy_text) % [enemy.current, enemy.maximum]


func show_result(result: Outcome.Result) -> void:
	var ended := result != Outcome.Result.ONGOING
	var appears := ended and not _end.visible
	if appears:
		_deaf_left = DEAF_SECONDS
		_press_counts = false
	_end.visible = ended
	_shade.visible = ended
	var message := tr("YOU_WON") if result == Outcome.Result.WON else tr("YOU_LOST")
	_end.text = message + "\n" + tr("TAP_TO_PLAY_AGAIN") if shows_message else ""
	if appears:
		_end.grab_focus()


## Lets this much time pass for the end message.
func advance(seconds: float) -> void:
	_deaf_left -= seconds


func _on_end_down() -> void:
	_press_counts = _deaf_left <= 0.0


func _on_end_pressed() -> void:
	if _press_counts:
		restart_requested.emit()
