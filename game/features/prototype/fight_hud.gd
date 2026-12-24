class_name FightHud
extends CanvasLayer
## Draws the health of both sides and, at the end, who won. One tap on the message asks to restart.

signal restart_requested

@onready var _hero: Label = $HeroHealth
@onready var _enemy: Label = $EnemyHealth
@onready var _end: Button = $End


func _ready() -> void:
	_end.pressed.connect(restart_requested.emit)


func show_health(hero: Health, enemy: Health) -> void:
	_hero.text = "Hero %d / %d" % [hero.current, hero.maximum]
	_enemy.text = "Enemy %d / %d" % [enemy.current, enemy.maximum]


func show_result(result: Outcome.Result) -> void:
	_end.visible = result != Outcome.Result.ONGOING
	var message := "You won!" if result == Outcome.Result.WON else "You lost!"
	_end.text = message + "\nTap to play again"
